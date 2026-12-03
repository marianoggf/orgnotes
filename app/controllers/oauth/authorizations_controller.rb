# The consent page Claude opens in the browser, "Conectar Claude con Affari Ferrari", behind the app's own sign-in: without a
# session it goes through Google's (or the developer one, locally) and comes back here. New shows the page, create is
# Permitir (back to the client with a code) and destroy is Cancelar (back with a no).
class OAuth::AuthorizationsController < ApplicationController
  before_action :set_authorization

  def new
  end

  def create
    redirect_to @authorization.allow(Current.user), allow_other_host: true
  end

  def destroy
    redirect_to @authorization.deny, allow_other_host: true
  end

  private
    def set_authorization
      @authorization = OAuth::Authorization.new(params.permit(*OAuth::Authorization::PARAMS))
      case @authorization.problem
      when :unknown_client, :bad_redirect_uri then render :invalid, status: :bad_request
      when :invalid_request then redirect_to @authorization.refusal, allow_other_host: true
      end
    end
end
