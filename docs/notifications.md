# Notifications and email

Open `/notifications` to see your own alerts, newest first. **Mark Read** updates the alert timestamp. Opening a conversation changes message read state separately.

| Trigger | Recipient path |
|---|---|
| Booking request or buyer cancellation, delivered-product review, customer message | `NotificationService.notify_supplier_users!` iterates `supplier.users` |
| Merchant booking update, merchant reply or order shipment/delivery | The relevant controller or `FulfillmentService` creates a notification for the buyer |

For a missing alert check the triggering record, event type, intended user and `read_at`. Supplier notification recipients come from supplier links. Check these separately from account membership. `NotificationsController#update` looks up the alert through the current user's notifications.

Email is a separate effect. For example, merchant acceptance and completion enqueue email, while every successful merchant booking transition creates an in-app alert. See [jobs and workers](jobs_and_workers.md). Check `spec/requests/notifications_spec.rb` and the workflow request spec when changing delivery.
