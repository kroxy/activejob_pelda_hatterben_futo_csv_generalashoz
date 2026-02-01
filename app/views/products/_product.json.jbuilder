json.extract! product, :id, :name, :price, :made, :created_at, :updated_at
json.url product_url(product, format: :json)
