class BindClinicActivationToExistingIdentity < ActiveRecord::Migration[8.1]
  def change
    add_column :clinic_memberships, :requires_existing_password, :boolean, null: false, default: true
    add_column :patient_accesses, :requires_existing_password, :boolean, null: false, default: true
  end
end
