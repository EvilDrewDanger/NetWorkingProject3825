class MatchmakingChannel < ApplicationCable::Channel
  def subscribed
    return reject unless current_user

    stream_from stream_name
    transmit({ status: "connected" })

    # Check if already matched
    if MatchmakingRegistry.instance.queued?(current_user.id)
      transmit({ status: "queued" })
    end
  end

  def join_queue
    return unless current_user

    MatchmakingRegistry.instance.join_queue(current_user)
    transmit({ status: "queued" })
  end

  def cancel_queue
    return unless current_user

    MatchmakingRegistry.instance.cancel_queue(current_user.id)
    transmit({ status: "cancelled" })
  end

  private

  def stream_name
    "matchmaking_#{current_user.id}"
  end
end
