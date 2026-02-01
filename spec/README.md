# Test Suite Dokumentáció

## Áttekintés

Az alkalmazás átfogó RSpec tesztkészlettel rendelkezik, amely lefedi a következő területeket:
- **Model tesztek**: Product model validációk és query-k
- **Controller tesztek**: ExportsController összes action
- **Job tesztek**: ProductExportJob háttérfeldolgozás
- **Integration tesztek**: CSV export workflow

## Telepítés

```powershell
cd C:\rails_projectek\teszt_webaruhaz
bundle install
bundle exec rails db:migrate RAILS_ENV=test
```

## Tesztek futtatása

### Összes teszt
```powershell
bundle exec rspec
```

### Specifikus teszt fájl
```powershell
bundle exec rspec spec/models/product_spec.rb
bundle exec rspec spec/controllers/exports_controller_spec.rb
bundle exec rspec spec/jobs/product_export_job_spec.rb
```

### Verbose output
```powershell
bundle exec rspec --format documentation
```

## Teszt lefedettség

### 1. Product Model (`spec/models/product_spec.rb`)
- ✅ Validációk
- ✅ Factory működése
- ✅ Query scope-ok (név, ár, ország szerinti szűrés)
- ✅ Kombinált szűrések

**7 példa, 0 hiba**

### 2. ExportsController (`spec/controllers/exports_controller_spec.rb`)

#### GET #index
- ✅ Sikeres válasz
- ✅ @exports változó hozzárendelése
- ✅ Fájlok listázása

#### POST #create
- ✅ Sikeres export létrehozás találatokkal
- ✅ Job sorba állítása
- ✅ Üres fájl létrehozása
- ✅ Hiba üzenet 0 találat esetén
- ✅ Job nem indul 0 találat esetén
- ✅ Ár szűrők (min, max, range)
- ✅ Ország szűrő

#### GET #status
- ✅ Processing státusz
- ✅ Completed státusz (_kész.csv)
- ✅ Failed státusz (_hiba.csv)
- ✅ 404 nem létező fájlnál

**17 példa, 0 hiba**

### 3. ProductExportJob (`spec/jobs/product_export_job_spec.rb`)

#### Alapvető export
- ✅ CSV fájl generálás
- ✅ Fájl átnevezés (_folyamatban → _kész)
- ✅ CSV fejléc
- ✅ Helyes rekordszám

#### Szűrések
- ✅ Név szűrő
- ✅ Minimum ár
- ✅ Maximum ár
- ✅ Ár range
- ✅ Ország szűrő
- ✅ Kombinált szűrők

#### Hibakezelés
- ✅ Hiba fájl létrehozás exception esetén
- ✅ Processing fájl törlése hiba esetén

#### Teljesítmény
- ✅ Batch processing nagy adathalmaznál (2500+ rekord)

**11 példa, 0 hiba**

## Test Helpers

### FactoryBot
```ruby
# Egyetlen termék
product = create(:product)

# Több termék
products = create_list(:product, 10)

# Build (nem menti)
product = build(:product, name: "Custom")
```

### Faker
A factory-k Faker-t használnak realisztikus tesztadatokhoz:
- `Faker::Commerce.product_name` - termék nevek
- `Faker::Commerce.price` - véletlenszerű árak
- `Faker::Address.country` - országok

## Cleanup

A tesztek után automatikusan:
- ✅ Adatbázis tranzakciók rollback-je
- ✅ Export fájlok törlése (`public/exports/*.csv`)
- ✅ Test job queue ürítése

## CI/CD Integráció

```yaml
# GitHub Actions példa
test:
  runs-on: windows-latest
  steps:
    - uses: actions/checkout@v2
    - name: Install dependencies
      run: bundle install
    - name: Setup test database
      run: bundle exec rails db:migrate RAILS_ENV=test
    - name: Run tests
      run: bundle exec rspec
```

## Konfigurációk

### rails_helper.rb
- FactoryBot integráció
- ActiveJob test adapter
- Automatikus cleanup

### .rspec
```
--require spec_helper
--format documentation
--color
```

## Teszt statisztikák

- **Összes példa**: 35
- **Sikeres**: 35 (100%)
- **Sikertelen**: 0
- **Futási idő**: ~4-5 másodperc
- **Fájlok betöltése**: ~7 másodperc

## Következő lépések

1. ✅ Model validációk hozzáadása (ha szükséges)
2. ✅ Request specs integrációs tesztekhez
3. ✅ System specs böngésző tesztekhez (Capybara)
4. ✅ Code coverage (SimpleCov)

## Hibakeresés

```powershell
# Verbose output
bundle exec rspec --format documentation --backtrace

# Egyetlen teszt futtatása
bundle exec rspec spec/models/product_spec.rb:10

# Pry debugger
# Add `binding.pry` a tesztbe és futtasd
```

## Függőségek

```ruby
# Gemfile
group :development, :test do
  gem 'rspec-rails'           # RSpec framework
  gem 'factory_bot_rails'     # Factory pattern
  gem 'faker'                 # Fake data
  gem 'rails-controller-testing' # Controller specs
end
```

## Best Practices

1. **Given-When-Then** struktúra használata
2. **Egy állítás per példa** (amikor lehetséges)
3. **Descriptive test names** - mi történik és miért
4. **Setup és teardown** - `before`, `after`, `let`
5. **Mocking és stubbing** - csak szükség esetén
6. **Factory-k használata** - fixture-ök helyett
7. **Test isolation** - minden teszt független
