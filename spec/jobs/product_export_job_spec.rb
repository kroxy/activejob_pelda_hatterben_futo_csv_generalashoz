require 'rails_helper'

RSpec.describe ProductExportJob, type: :job do
  let(:filename) { 'termekek_test_folyamatban.csv' }
  let(:file_path) { Rails.public_path.join('exports', filename) }
  let(:ready_filename) { 'termekek_test_kesz.csv' }
  let(:ready_file_path) { Rails.public_path.join('exports', ready_filename) }

  before do
    FileUtils.mkdir_p(File.dirname(file_path))
    File.write(file_path, '')
  end

  after do
    FileUtils.rm_f(file_path)
    FileUtils.rm_f(ready_file_path)
  end

  describe '#perform' do
    context 'with products matching filters' do
      before do
        create_list(:product, 10, name: 'Samsung Galaxy')
        create_list(:product, 5, name: 'Apple iPhone')
      end

      it 'exports products to CSV' do
        filters = { name: 'Samsung' }

        described_class.new.perform(filename, filters)

        expect(File.exist?(ready_file_path)).to be true
        csv_content = File.read(ready_file_path, encoding: 'UTF-8')
        expect(csv_content).to include('Samsung Galaxy')
      end

      it 'renames file to kész.csv when complete' do
        filters = { name: 'Samsung' }

        described_class.new.perform(filename, filters)

        expect(File.exist?(ready_file_path)).to be true
        expect(File.exist?(file_path)).to be false
      end

      it 'includes CSV headers' do
        filters = {}

        described_class.new.perform(filename, filters)

        csv_content = File.read(ready_file_path, encoding: 'UTF-8')
        expect(csv_content).to include('ID;Név;Ár;Gyártó;Létrehozva')
      end

      it 'exports correct number of records' do
        filters = { name: 'Samsung' }

        described_class.new.perform(filename, filters)

        csv_lines = File.readlines(ready_file_path, encoding: 'UTF-8')
        expect(csv_lines.size).to eq(11)
      end
    end

    context 'with price filters' do
      before do
        create(:product, name: 'Cheap', price: 5000)
        create(:product, name: 'Medium', price: 25_000)
        create(:product, name: 'Expensive', price: 75_000)
      end

      it 'filters by minimum price' do
        filters = { min_price: 20_000 }

        described_class.new.perform(filename, filters)

        csv_content = File.read(ready_file_path, encoding: 'UTF-8')
        expect(csv_content).to include('Medium')
        expect(csv_content).to include('Expensive')
        expect(csv_content).not_to include('Cheap')
      end

      it 'filters by maximum price' do
        filters = { max_price: 30_000 }

        described_class.new.perform(filename, filters)

        csv_content = File.read(ready_file_path, encoding: 'UTF-8')
        expect(csv_content).to include('Cheap')
        expect(csv_content).to include('Medium')
        expect(csv_content).not_to include('Expensive')
      end

      it 'filters by price range' do
        filters = { min_price: 10_000, max_price: 50_000 }

        described_class.new.perform(filename, filters)

        csv_content = File.read(ready_file_path, encoding: 'UTF-8')
        expect(csv_content).to include('Medium')
        expect(csv_content).not_to include('Cheap')
        expect(csv_content).not_to include('Expensive')
      end
    end

    context 'with country filter' do
      before do
        create(:product, made: 'Magyarország')
        create(:product, made: 'Kína')
      end

      it 'filters by country' do
        filters = { made: 'Magyar' }

        described_class.new.perform(filename, filters)

        csv_content = File.read(ready_file_path, encoding: 'UTF-8')
        expect(csv_content).to include('Magyarország')
        expect(csv_content).not_to include('Kína')
      end
    end

    context 'with combined filters' do
      before do
        create(:product, name: 'Samsung A', price: 15_000, made: 'Kína')
        create(:product, name: 'Samsung B', price: 35_000, made: 'Magyarország')
        create(:product, name: 'Apple C', price: 45_000, made: 'USA')
      end

      it 'applies all filters correctly' do
        filters = { name: 'Samsung', min_price: 20_000, made: 'Magyar' }

        described_class.new.perform(filename, filters)

        csv_lines = File.readlines(ready_file_path, encoding: 'UTF-8')
        expect(csv_lines.size).to eq(2)
      end
    end

    context 'with error handling' do
      it 'creates error file on exception' do
        allow(Product).to receive(:all).and_raise(StandardError.new('Test error'))

        filters = {}
        error_filename = filename.gsub('_folyamatban.csv', '_hiba.csv')
        error_file_path = Rails.public_path.join('exports', error_filename)

        expect do
          described_class.new.perform(filename, filters)
        end.to raise_error(StandardError)

        expect(File.exist?(error_file_path)).to be true
        error_content = File.read(error_file_path, encoding: 'UTF-8')
        expect(error_content).to include('HIBA')

        FileUtils.rm_f(error_file_path)
      end

      it 'deletes processing file on error' do
        allow(Product).to receive(:all).and_raise(StandardError.new('Test error'))

        filters = {}

        expect do
          described_class.new.perform(filename, filters)
        end.to raise_error(StandardError)

        expect(File.exist?(file_path)).to be false
      end
    end

    context 'with batch processing' do
      it 'handles large datasets in batches' do
        create_list(:product, 2500)

        filters = {}

        described_class.new.perform(filename, filters)

        csv_lines = File.readlines(ready_file_path, encoding: 'UTF-8')
        expect(csv_lines.size).to eq(2501)
      end
    end
  end
end
