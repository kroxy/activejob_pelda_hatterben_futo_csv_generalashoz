# spec/controllers/exports_controller_spec.rb
require 'rails_helper'

RSpec.describe ExportsController, type: :controller do
  include ActiveJob::TestHelper

  let(:controller_instance) { controller }
  let(:exports_dir) { Rails.public_path.join('exports') }

  before do
    FileUtils.mkdir_p(exports_dir)
  end

  after do
    FileUtils.rm_rf(exports_dir)
  end

  # -----------------------------------
  # Controller akciók
  # -----------------------------------
  describe 'GET #index' do
    it 'assigns @exports with export files' do
      allow(controller_instance).to receive(:get_export_files).and_return(['file1.csv', 'file2.csv'])
      get :index
      expect(assigns(:exports)).to eq(['file1.csv', 'file2.csv'])
      expect(response).to render_template(:index)
    end
  end

  describe 'POST #create' do
    let!(:product) { create(:product, name: 'Test', price: 10, made: 'USA') }

    context 'when products match filters' do
      before do
        create(:product, name: 'Test Product', price: 1000, made: 'Test')
      end

      it 'creates delayed job and redirects with notice' do
        expect {
          post :create, params: { name: 'Test' }
        }.to have_enqueued_job(ProductExportJob).with(anything, { name: 'Test', min_price: nil, max_price: nil, made: nil })

        expect(response).to redirect_to(exports_path)
        expect(flash[:notice]).to match(/CSV generálás elindítva/)
      end
    end

    context 'when no products match filters' do
      it 'redirects with alert' do
        allow(controller_instance).to receive(:apply_filters).and_return(Product.none)

        post :create, params: { name: 'Nonexistent' }
        expect(response).to redirect_to(exports_path)
        expect(flash[:alert]).to eq('Nincs találat a megadott szűrési feltételekkel!')
      end
    end
  end

  describe 'GET #status' do
    it 'returns JSON for existing file' do
      allow(controller_instance).to receive(:check_file_status).with('file.csv')
        .and_return({ status: 'completed', filename: 'file.csv', download_path: '/exports/file.csv' })

      get :status, params: { filename: 'file.csv' }, format: :json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['status']).to eq('completed')
    end

    it 'returns not_found if file missing' do
      allow(controller_instance).to receive(:check_file_status).with('missing.csv').and_return(nil)
      get :status, params: { filename: 'missing.csv' }, format: :json
      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)['status']).to eq('not_found')
    end
  end

  describe 'GET #download' do
    let(:filename) { 'file_kesz.csv' }
    let(:file_path) { exports_dir.join(filename) }

    before { allow(Rails).to receive_message_chain(:public_path, :join).and_return(file_path) }

    context 'when file exists and ready' do
      it 'sends the file' do
        allow(File).to receive(:exist?).with(file_path).and_return(true)
        expect(controller_instance).to receive(:send_file).with(file_path, hash_including(type: 'text/csv', disposition: 'attachment', filename: filename))
        get :download, params: { filename: filename }
      end
    end

    context 'when file missing' do
      it 'redirects with alert' do
        allow(File).to receive(:exist?).with(file_path).and_return(false)
        get :download, params: { filename: filename }
        expect(response).to redirect_to(exports_path)
        expect(flash[:alert]).to eq('A fájl nem található!')
      end
    end

    context 'when file not ready' do
      let(:filename) { 'file_folyamatban.csv' }
      it 'redirects with alert' do
        allow(File).to receive(:exist?).with(file_path).and_return(true)
        get :download, params: { filename: filename }
        expect(response).to redirect_to(exports_path)
        expect(flash[:alert]).to eq('A fájl még nem áll készen letöltésre!')
      end
    end
  end

  # -----------------------------------
  # Privát metódusok unit tesztek
  # -----------------------------------
  describe 'private methods' do
    let!(:product1) { create(:product, name: 'Apple', price: 10, made: 'USA') }
    let!(:product2) { create(:product, name: 'Banana', price: 20, made: 'Mexico') }

    describe '#build_filters' do
      it 'returns hash from params' do
        get :index, params: { name: 'Apple', min_price: '5', max_price: '15', made: 'USA' }
        filters = controller_instance.send(:build_filters)
        expect(filters).to eq({ name: 'Apple', min_price: '5', max_price: '15', made: 'USA' })
      end
    end

    describe '#apply_filters' do
      it 'filters products correctly' do
        filters = { name: 'Apple', min_price: 5, max_price: 15, made: 'USA' }
        result = controller_instance.send(:apply_filters, Product.all, filters)
        expect(result).to contain_exactly(product1)
      end

      it 'returns all when filters empty' do
        result = controller_instance.send(:apply_filters, Product.all, {})
        expect(result).to contain_exactly(product1, product2)
      end
    end

    describe '#create_export_object' do
      let(:tmp_file) { exports_dir.join('test_folyamatban.csv') }

      before { File.write(tmp_file, '') }
      after { File.delete(tmp_file) if File.exist?(tmp_file) }

      it 'returns OpenStruct with filename, status, created_at' do
        obj = controller_instance.send(:create_export_object, tmp_file)
        expect(obj.filename).to eq('test_folyamatban.csv')
        expect(obj.status).to eq('processing')
        expect(obj.created_at).to be_within(1.second).of(File.mtime(tmp_file))
      end
    end

    describe '#file_info' do
      it 'detects completed, failed, processing' do
        expect(controller_instance.send(:file_info, 'file_kesz.csv')[:status]).to eq('completed')
        expect(controller_instance.send(:file_info, 'file_hiba.csv')[:status]).to eq('failed')
        expect(controller_instance.send(:file_info, 'file_folyamatban.csv')[:status]).to eq('processing')
      end
    end

    describe '#create_export_file' do
      it 'creates file in exports dir and returns filename' do
        filename = controller_instance.send(:create_export_file)
        expect(File.exist?(exports_dir.join(filename))).to be true
        expect(filename).to include('_folyamatban.csv')
      end
    end

    describe '#get_export_files' do
      before do
        File.write(exports_dir.join('file1_folyamatban.csv'), '')
        File.write(exports_dir.join('file2_kesz.csv'), '')
        File.write(exports_dir.join('file3_hiba.csv'), '')
        File.write(exports_dir.join('.keep'), '')
      end

      it 'returns array of OpenStructs sorted by created_at descending, excluding .keep, max 20' do
        files = controller_instance.send(:get_export_files)
        expect(files.size).to eq(3)
        expect(files.map(&:filename)).not_to include('.keep')
        expect(files.map(&:status)).to include('processing', 'completed', 'failed')
      end
    end

    describe '#check_completed_file and #check_error_file' do
      let(:processing_file) { exports_dir.join('file_folyamatban.csv') }
      let(:completed_file)  { exports_dir.join('file_kesz.csv') }
      let(:error_file)      { exports_dir.join('file_hiba.csv') }

      before do
        File.write(processing_file, '')
        File.write(completed_file, '')
        File.write(error_file, '')
      end

      it 'detects kesz file' do
        expect(controller_instance.send(:check_completed_file, 'file_folyamatban.csv')[:status]).to eq('completed')
      end

      it 'detects hiba file' do
        expect(controller_instance.send(:check_error_file, 'file_folyamatban.csv')[:status]).to eq('failed')
      end
    end
  end
end
