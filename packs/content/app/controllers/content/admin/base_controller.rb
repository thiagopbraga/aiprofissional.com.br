module Content
  module Admin
    class BaseController < ApplicationController
      include Identity::Authentication

      layout "content/admin"
    end
  end
end
