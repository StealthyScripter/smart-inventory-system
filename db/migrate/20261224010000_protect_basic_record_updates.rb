class ProtectBasicRecordUpdates < ActiveRecord::Migration[8.1]
  def change
    %i[properties tenants rent_entries patients appointments].each do |table|
      add_column table, :lock_version, :integer, null: false, default: 0
    end
  end
end
