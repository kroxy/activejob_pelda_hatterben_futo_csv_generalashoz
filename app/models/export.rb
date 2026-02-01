class Export < ApplicationRecord
  serialize :filters, JSON

  def processing?
    %w[processing pending].include?(status)
  end

  def completed?
    status == 'completed'
  end

  def failed?
    status == 'failed'
  end

  def download_path
    "/exports/#{filename}"
  end

  def ready?
    filename.include?('_kész.csv')
  end
end
