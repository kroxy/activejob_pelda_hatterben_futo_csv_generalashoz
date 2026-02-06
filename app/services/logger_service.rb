class LoggerService
  def self.log(message)
    Rails.logger.info(message)
  end
end
