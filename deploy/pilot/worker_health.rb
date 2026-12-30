require "socket"
healthy = SolidQueue::Process.where(hostname: Socket.gethostname, kind: "Worker")
  .where("last_heartbeat_at > ?", 3.minutes.ago).exists?
abort "No recent worker heartbeat in this container" unless healthy
