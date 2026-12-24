class BusinessesController < Workspace::BaseController
  def edit
    @account = workspace_account
  end

  def update
    @account = workspace_account
    if @account.update(params.require(:account).permit(:name))
      redirect_to edit_business_path, notice: "Business updated.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end
end
