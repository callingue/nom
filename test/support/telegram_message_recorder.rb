class TelegramMessageRecorder
  attr_reader :messages

  def initialize
    @messages = []
  end

  def send_message(chat_id:, text:)
    messages << { chat_id: chat_id, text: text }
  end

  def job(job_class)
    client = self
    job_class.new.tap { |job| job.define_singleton_method(:bot_client) { client } }
  end
end
