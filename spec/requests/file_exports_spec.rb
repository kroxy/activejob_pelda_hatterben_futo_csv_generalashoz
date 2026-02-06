require 'rails_helper'

RSpec.describe "FileExports", type: :request do
  describe "GET /index" do
    it "returns http success" do
      get "/file_exports/index"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /export" do
    it "returns http success" do
      get "/file_exports/export"
      expect(response).to have_http_status(:success)
    end
  end

end
