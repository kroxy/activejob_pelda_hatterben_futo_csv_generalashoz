puts "Jelenlegi termékek száma: #{Product.count}"

puts "200000 új teszttermék hozzáadása..."

categories = ["Elektronika", "Ruházat", "Könyvek", "Játékok", "Sportszerek", "Bútorok", "Élelmiszer", "Kozmetikumok", "Háztartási cikkek", "Kertészet"]
brands = ["Samsung", "Apple", "Nike", "Adidas", "Sony", "LG", "Philips", "Bosch", "Siemens", "Panasonic"]
countries = ["Magyarország", "Kína", "Németország", "USA", "Japán", "Dél-Korea", "Olaszország", "Franciaország", "Egyesült Királyság", "Lengyelország"]

batch_size = 1000
total = 200000
batches = total / batch_size
starting_index = Product.maximum(:id) || 0

batches.times do |batch|
  products = []
  
  batch_size.times do |i|
    index = starting_index + batch * batch_size + i + 1
    products << Product.new(
      name: "#{categories.sample} - #{brands.sample} #{index}",
      price: rand(1000..100000).round(2),
      made: countries.sample
    )
  end
  
  Product.import products
  print "\rHozzáadva: #{(batch + 1) * batch_size}/#{total}"
end

puts "\n✓ Sikeresen hozzáadva! Összes termék: #{Product.count}"
