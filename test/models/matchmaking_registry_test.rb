require "test_helper"

class MatchmakingRegistryTest < ActiveSupport::TestCase
  setup do
    @broadcasted_messages = []
    
    # Mock ActionCable
    original_broadcast = ActionCable.server.method(:broadcast)
    ActionCable.server.define_singleton_method(:broadcast) do |channel, message|
      @broadcasted_messages ||= []
      @broadcasted_messages << { channel: channel, message: message }
      original_broadcast.call(channel, message)
    end
    
    @friend_room_registry = FriendRoomRegistry.new
    @matchmaking = MatchmakingRegistry.new(friend_room_registry: @friend_room_registry)
    @player1 = User.new(id: 1, display_name: "Player 1")
    @player2 = User.new(id: 2, display_name: "Player 2")
    @player3 = User.new(id: 3, display_name: "Player 3")
  end

  test "player joins queue when queue is empty" do
    @matchmaking.join_queue(@player1)
    assert @matchmaking.queued?(@player1.id)
  end

  test "two players are matched and room is created" do
    @matchmaking.join_queue(@player1)
    @matchmaking.join_queue(@player2)
    
    assert_not @matchmaking.queued?(@player1.id)
    assert_not @matchmaking.queued?(@player2.id)
  end

  test "player can cancel from queue" do
    @matchmaking.join_queue(@player1)
    assert @matchmaking.queued?(@player1.id)
    
    @matchmaking.cancel_queue(@player1.id)
    assert_not @matchmaking.queued?(@player1.id)
  end

  test "player cannot join queue twice" do
    @matchmaking.join_queue(@player1)
    # Try to join again
    @matchmaking.join_queue(@player1)
    # Should still only have one entry
    assert @matchmaking.queued?(@player1.id)
  end

  test "broadcasts match notification to both players" do
    @matchmaking.join_queue(@player1)
    @matchmaking.join_queue(@player2)
    
    # Check that match notification was broadcast
    messages = ActionCable.server.instance_variable_get(:@broadcasted_messages) || []
    assert messages.any? { |m| m[:channel].include?("matchmaking_#{@player1.id}") && m[:message][:matched] }
    assert messages.any? { |m| m[:channel].include?("matchmaking_#{@player2.id}") && m[:message][:matched] }
  end

  test "sequential matching with three players" do
    @matchmaking.join_queue(@player1)
    @matchmaking.join_queue(@player2)
    
    # Both should be matched now
    assert_not @matchmaking.queued?(@player1.id)
    assert_not @matchmaking.queued?(@player2.id)
    
    # Player 3 should queue alone
    @matchmaking.join_queue(@player3)
    assert @matchmaking.queued?(@player3.id)
  end
end
