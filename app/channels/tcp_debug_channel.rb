# frozen_string_literal: true

# The TCP debug console's own room (#3): the tcp_debug root action broadcasts every probe result
# here. Admins only, and independent of thecore_backend_commons' record-change setting
# (action_cable.broadcast_record_changes): until 3.2.0 the results went to its shared "messages"
# room, which every authenticated user could read when that setting was on, and nobody otherwise.
# ApplicationCable::Channel and the connection's current_user come from the host
# (thecore_backend_commons' CableConnectionConcern).
class TcpDebugChannel < ApplicationCable::Channel
  ROOM = 'tcp_debug'

  def self.broadcast_result(status:, message:)
    ActionCable.server.broadcast(ROOM, { topic: :tcp_debug, status: status, message: message })
  end

  def subscribed
    return reject unless current_user.respond_to?(:admin?) && current_user.admin?

    stream_from ROOM
  end
end
