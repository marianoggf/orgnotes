# What a phone shares to the app from another one (decision 134). Android posts it to create when the user picks the
# app in its "Compartir" list (the manifest's share_target): it's kept as the user's, and its page asks where it goes.
#
# Android's post isn't one of the app's forms, so it brings no token, and it comes whether or not the session is
# open: it's taken with the session locked, and the page it goes to asks for the PIN and comes back. All it does is
# leave what came waiting for whoever is signed in; nothing is written on a card from here. With no session at all
# there's nobody to keep it for: the sign-in page says to share it again.
class SharesController < ApplicationController
  skip_forgery_protection only: :create
  allow_unauthenticated_access only: :create

  def create
    return redirect_to new_session_path, alert: t(".sign_in") unless resume_session

    if share = Share.receive(Current.user, **params.permit(:title, :text, :url).to_h.symbolize_keys, files: params[:files])
      redirect_to share, status: :see_other
    else
      redirect_to root_path, status: :see_other, alert: t(".nothing")
    end
  end

  def show
    @share = Current.user.shares.find(params[:id])
  end
end
