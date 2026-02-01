require 'rails_helper'

RSpec.describe ExportsController, type: :controller do
  describe 'GET #index' do
    it 'returns http success' do
      get :index
      expect(response).to have_http_status(:success)
    end

    it 'assigns @exports' do
      get :index
      expect(assigns(:exports)).to be_an(Array)
    end

    context 'with existing export files' do
      before do
        allow(controller).to receive(:get_export_files).and_return([
                                                                     OpenStruct.new(filename: 'test_kész.csv', created_at: Time.zone.now, status: 'completed')
                                                                   ])
      end

      it 'displays export files' do
        get :index
        expect(assigns(:exports).size).to eq(1)
      end
    end
  end

  describe 'POST #create' do
    context 'with valid filters returning results' do
      before do
        create_list(:product, 5, name: 'Samsung Galaxy')
      end

      it 'creates export file and redirects' do
        post :create, params: { name: 'Samsung' }
        expect(response).to redirect_to(exports_path)
        expect(flash[:notice]).to include('CSV generálás elindítva')
      end

      it 'enqueues ProductExportJob' do
        expect do
          post :create, params: { name: 'Samsung' }
        end.to have_enqueued_job(ProductExportJob)
      end

      it 'creates empty export file' do
        post :create, params: { name: 'Samsung' }

        files = Rails.root.glob('public/exports/*.csv')
        expect(files.any? { |f| f.to_s.include?('folyamatban.csv') }).to be true
      end
    end

    context 'with filters returning no results' do
      it 'shows alert and does not create file' do
        post :create, params: { name: 'NonExistentProduct12345' }

        expect(response).to redirect_to(exports_path)
        expect(flash[:alert]).to eq('Nincs találat a megadott szűrési feltételekkel!')
      end

      it 'does not enqueue job' do
        expect do
          post :create, params: { name: 'NonExistentProduct12345' }
        end.not_to have_enqueued_job(ProductExportJob)
      end
    end

    context 'with price range filters' do
      before do
        create(:product, name: 'Cheap Product', price: 5000)
        create(:product, name: 'Expensive Product', price: 50_000)
      end

      it 'filters by minimum price' do
        post :create, params: { min_price: 40_000 }
        expect(flash[:notice]).to include('1 termék')
      end

      it 'filters by maximum price' do
        post :create, params: { max_price: 10_000 }
        expect(flash[:notice]).to include('1 termék')
      end

      it 'filters by price range' do
        post :create, params: { min_price: 4000, max_price: 10_000 }
        expect(flash[:notice]).to include('1 termék')
      end
    end

    context 'with country filter' do
      before do
        create(:product, made: 'Magyarország')
        create(:product, made: 'Kína')
      end

      it 'filters by country' do
        post :create, params: { made: 'Magyar' }
        expect(flash[:notice]).to include('1 termék')
      end
    end
  end

  describe 'GET #status' do
    let(:filename) { 'termekek_20260201_120000_folyamatban.csv' }
    let(:file_path) { Rails.public_path.join('exports', filename) }

    context 'with existing file' do
      before do
        FileUtils.mkdir_p(File.dirname(file_path))
        File.write(file_path, 'test content')
      end

      after do
        FileUtils.rm_f(file_path)
      end

      it 'returns processing status' do
        get :status, params: { filename: filename }

        json_response = response.parsed_body
        expect(json_response['status']).to eq('processing')
        expect(json_response['filename']).to eq(filename)
      end
    end

    context 'with completed file' do
      let(:ready_filename) { 'termekek_20260201_120000_kész.csv' }
      let(:ready_file_path) { Rails.public_path.join('exports', ready_filename) }

      before do
        FileUtils.mkdir_p(File.dirname(ready_file_path))
        File.write(ready_file_path, 'completed content')
      end

      after do
        FileUtils.rm_f(ready_file_path)
      end

      it 'returns completed status when checking folyamatban file' do
        get :status, params: { filename: filename }

        json_response = response.parsed_body
        expect(json_response['status']).to eq('completed')
        expect(json_response['filename']).to eq(ready_filename)
      end
    end

    context 'with error file' do
      let(:error_filename) { 'termekek_20260201_120000_hiba.csv' }
      let(:error_file_path) { Rails.public_path.join('exports', error_filename) }

      before do
        FileUtils.mkdir_p(File.dirname(error_file_path))
        File.write(error_file_path, 'error content')
      end

      after do
        FileUtils.rm_f(error_file_path)
      end

      it 'returns failed status' do
        get :status, params: { filename: filename }

        json_response = response.parsed_body
        expect(json_response['status']).to eq('failed')
        expect(json_response['filename']).to eq(error_filename)
      end
    end

    context 'with non-existent file' do
      it 'returns 404' do
        get :status, params: { filename: 'nonexistent.csv' }
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
