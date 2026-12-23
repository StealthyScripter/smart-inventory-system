# Jobs and workers

## Stock reservation expiry

Timed holds enqueue [ExpireStockReservationJob](../app/jobs/expire_stock_reservation_job.rb) on the default queue at the selected UTC time. Check the production Solid Queue dispatcher and worker when a deadline has passed and the hold is still active. Inspect the reservation's expiry and release fields before retrying the job with its original ID. Early and duplicate executions leave balances unchanged. The test adapter records scheduled jobs without running them. Development's in-memory scheduler loses pending jobs on restart.

## Notification email

[NotificationEmailJob](../app/jobs/notification_email_job.rb) uses the `mailers` queue. It receives a mailer name, action and record, then calls `deliver_now` inside the job. Standard errors retry at five-minute intervals with three attempts configured. Keep mailer names and actions under application control.

1. Find the enqueue site with `git grep NotificationEmailJob app`. Inspect its conditions. A saved [notification](notifications.md) alone does not prove email was enqueued.
2. Check the effective adapter with `ruby bin/rails runner "puts ActiveJob::Base.queue_adapter.class.name"` in the intended environment. Production uses Solid Queue with a separate queue connection. Check [database configuration](../config/database.yml) and [worker configuration](../config/queue.yml).
3. Verify a worker covers `mailers`. Production can use `ruby bin/jobs` in the configured environment or the Puma plugin enabled by `SOLID_QUEUE_IN_PUMA`. Check existing processes before starting another.
4. Trace the job ID through enqueue, execution, retries and mail delivery. Check for missing records, template errors and delivery configuration. Confirm whether an earlier attempt delivered before retrying. Keep real recipient addresses out of shared logs.

Use isolated test records to exercise booking, message, review and fulfillment paths. See the [developer verification commands](developer_guide.md#verify-and-maintain).
