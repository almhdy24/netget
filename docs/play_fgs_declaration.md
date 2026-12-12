# Google Play foreground service declaration

NetGet uses the `dataSync` foreground service for user-requested HTTP and HTTPS downloads. A persistent progress notification identifies ongoing transfers and opens NetGet for pause, resume and cancel. Foreground status ends when there are no active transfers.

Android 15 and later limit background `dataSync` foreground services to a cumulative six hours per 24-hour period. On timeout NetGet stops the foreground service, asks the engine to flush and pause transfers, and posts a notification where permitted. Android can terminate the process before cleanup ends. The last durable byte checkpoint is used when the user reopens NetGet. NetGet does not start a data-sync foreground service at boot.

The app declares internet, network-state, foreground-service, data-sync foreground-service and notification permissions. It opens Android app settings for optional battery adjustments. There is no direct battery-exemption request, boot receiver, broad file access or media permission.

In Play Console, declare the user-initiated data transfer use case and demonstrate an ongoing transfer from Add URL through the notification and back to the queue. Check notification denial, background continuation, timeout and interrupted-task recovery on a device before production rollout.
