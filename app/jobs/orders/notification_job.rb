module Orders
  class NotificationJob < ApplicationJob
    private

    def send_telegram_message(user, text)
      bot_client.send_message(chat_id: user.telegram_id, text: text.truncate(Telegram::BotClient::MAX_MESSAGE_LENGTH))
    end

    def bot_client
      Telegram::BotClient.new
    end
  end
end
