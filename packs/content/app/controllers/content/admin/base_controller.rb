module Content
  module Admin
    class BaseController < ApplicationController
      include Identity::Authentication

      layout "admin"
    end
  end
end
