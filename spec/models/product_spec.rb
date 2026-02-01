require 'rails_helper'

RSpec.describe Product, type: :model do
  describe 'validations' do
    it 'is valid with valid attributes' do
      product = build(:product)
      expect(product).to be_valid
    end
  end

  describe 'factory' do
    it 'creates a valid product' do
      product = create(:product)
      expect(product).to be_persisted
      expect(product.name).to be_present
      expect(product.price).to be_present
      expect(product.made).to be_present
    end

    it 'generates unique names' do
      product1 = create(:product)
      product2 = create(:product)
      expect(product1.name).not_to eq(product2.name)
    end
  end

  describe 'scopes and queries' do
    before do
      create(:product, name: 'Samsung Galaxy', price: 50_000, made: 'Kína')
      create(:product, name: 'Apple iPhone', price: 80_000, made: 'USA')
      create(:product, name: 'Samsung Note', price: 60_000, made: 'Kína')
    end

    it 'filters by name' do
      results = described_class.where(described_class.arel_table[:name].matches('%Samsung%'))
      expect(results.count).to eq(2)
    end

    it 'filters by price range' do
      results = described_class.where(price: 55_000..85_000)
      expect(results.count).to eq(2)
    end

    it 'filters by country' do
      results = described_class.where(described_class.arel_table[:made].matches('%Kína%'))
      expect(results.count).to eq(2)
    end

    it 'combines multiple filters' do
      results = described_class.where(described_class.arel_table[:name].matches('%Samsung%'))
                               .where(price: 55_000..)
      expect(results.count).to eq(1)
      expect(results.first.name).to include('Note')
    end
  end
end
