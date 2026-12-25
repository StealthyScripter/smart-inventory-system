class PropertyUploads
  def self.attach!(record, files, actor:)
    uploads = Array(files).reject(&:blank?)
    raise ArgumentError, "At most ten files per upload" if uploads.size > 10
    uploads.each do |upload|
      raise ArgumentError, "Upload a new file, not an existing attachment token" unless upload.is_a?(ActionDispatch::Http::UploadedFile)
      raise ArgumentError, "Files must be at most 10MB" if upload.size > 10.megabytes
      head = upload.read(32)
      upload.rewind
      valid = case upload.content_type
      when "application/pdf" then head.start_with?("%PDF-")
      when "image/png" then head.start_with?("\x89PNG\r\n\x1A\n".b)
      when "image/jpeg" then head.start_with?("\xFF\xD8\xFF".b)
      when "image/webp" then head.start_with?("RIFF") && head[8, 4] == "WEBP"
      when "text/plain" then !head.include?("\x00")
      else false
      end
      raise ArgumentError, "File contents must match a supported image, PDF or plain-text type" unless valid
      document = PropertyDocument.new(account: record.account, record: record, uploader: actor)
      document.file.attach(upload)
      document.save!
    end
  end
end
