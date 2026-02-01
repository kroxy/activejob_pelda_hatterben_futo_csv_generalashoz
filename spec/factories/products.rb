FactoryBot.define do
  factory :product do
    sequence(:name) { |n| "#{Faker::Commerce.product_name} #{n}" }
    price { Faker::Commerce.price(range: 1000..100_000) }
    made { Faker::Address.country }
  end
end
