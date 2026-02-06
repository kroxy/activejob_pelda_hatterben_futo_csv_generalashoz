require 'csv'

class FileExportJob < ApplicationJob
  queue_as :default

  def perform(filters, filename)
    export_dir = Rails.root.join('tmp', 'export_files')
    FileUtils.mkdir_p(export_dir)
    
    # Fájlnév "folyamatban" állapottal
    base_name = filename.sub('.csv', '')
    in_progress_filename = "#{base_name}_folyamatban.csv"
    completed_filename = "#{base_name}_kesz.csv"
    
    in_progress_path = export_dir.join(in_progress_filename)
    completed_path = export_dir.join(completed_filename)
    
    begin
      # 1. Fájl létrehozása üres header-rel (azonnal látható a listában)
      CSV.open(in_progress_path, 'w', col_sep: ';', encoding: 'UTF-8') do |csv|
        csv << ['ID', 'Név', 'Ár', 'Gyártó', 'Létrehozva']
      end
      
      Rails.logger.info("CSV export indítva: #{in_progress_path}")
      
      # 2. Adatbázis lekérdezés a Job-ban
      file_adat_tomb = build_file_adat_tomb(filters)
      
      # 3. Adatok hozzáfűzése batch-enként (append mode)
      CSV.open(in_progress_path, 'a', col_sep: ';', encoding: 'UTF-8') do |csv|
        file_adat_tomb.each_slice(100) do |batch|
          batch.each do |row|
            csv << row.values
          end
        end
      end
      
      # 4. Átnevezés "kész" állapotra
      File.rename(in_progress_path, completed_path)
      
      Rails.logger.info("CSV export befejezve: #{completed_path} (#{file_adat_tomb.size} sor)")
    rescue StandardError => e
      # Töröljük a folyamatban lévő fájlt hiba esetén
      File.delete(in_progress_path) if File.exist?(in_progress_path)
      Rails.logger.error("CSV export hiba: #{e.message}")
      raise e
    end
  end

  private

  def build_file_adat_tomb(filters)
    # Adatbázis lekérdezés szűrési feltételekkel
    query = Product.all
    query = query.where(Product.arel_table[:name].matches("%#{filters[:name]}%")) if filters[:name].present?
    query = query.where(price: (filters[:min_price])..) if filters[:min_price].present?
    query = query.where(price: ..(filters[:max_price])) if filters[:max_price].present?
    
    # Adatok tömbbe gyűjtése (Hash formátumban)
    query.limit(1000).map do |product|
      {
        'ID' => product.id,
        'Név' => product.name,
        'Ár' => product.price,
        'Gyártó' => product.made,
        'Létrehozva' => product.created_at.strftime('%Y-%m-%d %H:%M:%S')
      }
    end
  end
end
