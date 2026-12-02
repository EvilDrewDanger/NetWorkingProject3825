require "set"

class MatchmakingRegistry
  EMPTY_GRACE_PERIOD = 10

  def initialize(friend_room_registry: FriendRoomRegistry.instance,
                 clock: -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) },
                 scheduler: ->(delay, &block) { Concurrent::ScheduledTask.execute(delay, &block) },
                 random: SecureRandom)
    @queue = []
    @queue_mutex = Mutex.new
    @friend_room_registry = friend_room_registry
    @clock = clock
    @scheduler = scheduler
    @random = random
  end

  def join_queue(user)
    @queue_mutex.synchronize do
      return if @queue.any? { |entry| entry[:user_id] == user.id }

      if @queue.empty?
        @queue.push(user_entry(user))
      else
        opponent_entry = @queue.shift
        match_users(opponent_entry, user)
      end
    end
  end

  def cancel_queue(user_id)
    @queue_mutex.synchronize do
      @queue.delete_if { |entry| entry[:user_id] == user_id }
    end
  end

  def queued?(user_id)
    @queue_mutex.synchronize do
      @queue.any? { |entry| entry[:user_id] == user_id }
    end
  end

  private

  def user_entry(user)
    { user_id: user.id, user: user }
  end

  def match_users(player1_entry, player2)
    # Create a friend room with both players
    user1 = player1_entry[:user]
    room = @friend_room_registry.create(user1, matchmaking: true)
    @friend_room_registry.join(room[:code], player2)

    # Broadcast to both players to redirect
    ActionCable.server.broadcast("matchmaking_#{user1.id}", { matched: true, room_code: room[:code] })
    ActionCable.server.broadcast("matchmaking_#{player2.id}", { matched: true, room_code: room[:code] })
  end

  INSTANCE = new

  def self.instance
    INSTANCE
  end
end
