require 'ostruct'

class ExportsController < ApplicationController
  def index
    @exports = get_export_files
  end

  def create
    filters = build_filters
    query = apply_filters(Product.all, filters)

    if query.none?
      redirect_to exports_path, alert: 'Nincs találat a megadott szűrési feltételekkel!'
      return
    end

    filename = create_export_file
    ProductExportJob.perform_later(filename, filters)

    redirect_to exports_path, notice: "CSV generálás elindítva a háttérben! (#{query.count} termék)"
  end

  def status
    filename = params[:filename]
    file_status = check_file_status(filename)

    if file_status
      render json: file_status
    else
      render json: { status: 'not_found' }, status: :not_found
    end
  end

  def download
    filename = params[:filename]
    file_path = Rails.public_path.join('exports', filename)

    unless File.exist?(file_path)
      redirect_to exports_path, alert: 'A fájl nem található!'
      return
    end

    unless filename.include?('_kesz.csv') || filename.include?('_hiba.csv')
      redirect_to exports_path, alert: 'A fájl még nem áll készen letöltésre!'
      return
    end

    send_file file_path, type: 'text/csv', disposition: 'attachment', filename: filename
  end

  private

  def build_filters
    {
      name: params[:name],
      min_price: params[:min_price],
      max_price: params[:max_price],
      made: params[:made]
    }
  end

  def apply_filters(query, filters)
    query = query.where(Product.arel_table[:name].matches("%#{filters[:name]}%")) if filters[:name].present?
    query = query.where(price: (filters[:min_price])..) if filters[:min_price].present?
    query = query.where(price: ..(filters[:max_price])) if filters[:max_price].present?
    query = query.where(Product.arel_table[:made].matches("%#{filters[:made]}%")) if filters[:made].present?
    query
  end

  def create_export_file
    timestamp = Time.zone.now.strftime('%Y%m%d_%H%M%S')
    filename = "termekek_#{timestamp}_folyamatban.csv"
    file_path = Rails.public_path.join('exports', filename)

    FileUtils.mkdir_p(File.dirname(file_path))
    File.write(file_path, '')

    filename
  end

  def check_file_status(filename)
    file_path = Rails.public_path.join('exports', filename)

    return file_info(filename) if File.exist?(file_path)

    check_completed_file(filename) || check_error_file(filename)
  end

  def file_info(filename)
    status = if filename.include?('_kesz.csv')
               'completed'
             elsif filename.include?('_hiba.csv')
               'failed'
             else
               'processing'
             end

    { status: status, filename: filename, download_path: "/exports/#{filename}" }
  end

  def check_completed_file(filename)
    ready_filename = filename.gsub('_folyamatban.csv', '_kesz.csv')
    ready_file_path = Rails.public_path.join('exports', ready_filename)

    file_info(ready_filename) if File.exist?(ready_file_path)
  end

  def check_error_file(filename)
    error_filename = filename.gsub('_folyamatban.csv', '_hiba.csv')
    error_file_path = Rails.public_path.join('exports', error_filename)

    file_info(error_filename) if File.exist?(error_file_path)
  end

  def get_export_files
    exports_dir = Rails.public_path.join('exports')
    return [] unless Dir.exist?(exports_dir)

    Dir.glob(File.join(exports_dir, '*.csv'))
       .map { |file_path| create_export_object(file_path) }
       .compact
       .sort_by(&:created_at)
       .reverse
       .first(20)
  end

  def create_export_object(file_path)
    filename = File.basename(file_path)
    return nil if filename == '.keep'

    status = if filename.include?('_kesz.csv')
               'completed'
             elsif filename.include?('_hiba.csv')
               'failed'
             else
               'processing'
             end

    OpenStruct.new(filename: filename, created_at: File.mtime(file_path), status: status)
  end
end
