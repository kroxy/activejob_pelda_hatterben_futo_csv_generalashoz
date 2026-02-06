require 'rails_helper'

RSpec.describe UserService do
  describe '.call' do
    it 'meghívja a LoggerService.log metódust' do
      expect(LoggerService).to receive(:log).with('UserService fut')
      UserService.call
    end

    it 'logol a Rails.logger-be' do
      expect(Rails.logger).to receive(:info).with('UserService fut')
      UserService.call
    end
  end
end

RSpec.describe LoggerService do
  describe '.log' do
    it 'logol a Rails.logger-be' do
      expect(Rails.logger).to receive(:info).with('Test message')
      LoggerService.log('Test message')
    end

    it 'továbbítja az üzenetet a Rails.logger.info-nak' do
      allow(Rails.logger).to receive(:info)
      LoggerService.log('Another message')
      expect(Rails.logger).to have_received(:info).with('Another message')
    end
  end
end
