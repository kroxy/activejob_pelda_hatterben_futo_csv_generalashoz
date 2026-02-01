require 'csv'

class ProductExportJob < ApplicationJob
  queue_as :default

  def perform(filename, filters)
    file_path = Rails.public_path.join('exports', filename)
    FileUtils.mkdir_p(File.dirname(file_path))

    begin
      query = Product.all
      query = query.where(Product.arel_table[:name].matches("%#{filters[:name]}%")) if filters[:name].present?
      query = query.where(price: (filters[:min_price])..) if filters[:min_price].present?
      query = query.where(price: ..(filters[:max_price])) if filters[:max_price].present?
      query = query.where(Product.arel_table[:made].matches("%#{filters[:made]}%")) if filters[:made].present?

      record_count = 0
      File.open(file_path, 'w:UTF-8') do |file|
        csv = CSV.new(file, col_sep: ';', headers: true)
        csv << %w[ID Név Ár Gyártó Létrehozva]

        query.find_in_batches(batch_size: 1000) do |batch|
          batch.each do |product|
            csv << [
              product.id,
              product.name,
              product.price,
              product.made,
              product.created_at
            ]
            record_count += 1
          rescue StandardError => e
            Rails.logger.error("Failed to export product #{product.id}: #{e.message}")
          end
        end
      end

      raise 'No records were exported' if record_count.zero?

      ready_filename = filename.gsub('_folyamatban.csv', '_kesz.csv')
      ready_file_path = Rails.public_path.join('exports', ready_filename)
      FileUtils.mv(file_path, ready_file_path)

      Rails.logger.info("Export completed: #{ready_filename} (#{record_count} records)")
    rescue StandardError => e
      Rails.logger.error("Export failed for #{filename}: #{e.message}\n#{e.backtrace.first(5).join("\n")}")

      error_filename = filename.gsub('_folyamatban.csv', '_hiba.csv')
      error_file_path = Rails.public_path.join('exports', error_filename)

      File.write(error_file_path,
                 "HIBA történt az exportálás során:\n\n#{e.message}\n\nIdőpont: #{Time.zone.now}\n\nKérjük próbálja meg később!")

      FileUtils.rm_f(file_path)

      raise e
    end
  end
end
