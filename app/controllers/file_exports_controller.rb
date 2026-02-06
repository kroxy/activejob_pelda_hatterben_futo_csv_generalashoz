require 'ostruct'

class FileExportsController < ApplicationController
  def index
    @export_files = get_export_files
  end
  

  def list
    @export_files = get_export_files
    render partial: 'files_table', locals: { export_files: @export_files }
  end

  def export
    # Szűrési paraméterek összegyűjtése
    filters = build_filters
    
    # Fájlnév generálása
    filename = "export_#{Time.zone.now.strftime('%Y%m%d_%H%M%S')}.csv"
    
    # Delayed Job indítása háttérben (csak a szűrési paramétereket adjuk át)
    FileExportJob.perform_later(filters, filename)
    
    redirect_to file_exports_index_path, notice: "Export indítva! Fájl: #{filename}"
  end

  def download
    filename = params[:filename]
    file_path = Rails.root.join('tmp', 'export_files', filename)

    unless File.exist?(file_path)
      redirect_to file_exports_index_path, alert: 'A fájl nem található!'
      return
    end

    send_file file_path, type: 'text/csv', disposition: 'attachment', filename: filename
  end

  private

  def build_filters
    {
      name: params[:name],
      min_price: params[:min_price],
      max_price: params[:max_price]
    }
  end

  def get_export_files
    export_dir = Rails.root.join('tmp', 'export_files')
    return [] unless Dir.exist?(export_dir)

    Dir.glob(File.join(export_dir, '*.csv'))
       .map { |file_path| create_file_object(file_path) }
       .sort_by(&:created_at)
       .reverse
       .first(10)
  end

  def create_file_object(file_path)
    OpenStruct.new(
      filename: File.basename(file_path),
      created_at: File.mtime(file_path),
      size: File.size(file_path),
      path: file_path
    )
  end
end
