require "test_helper"

class MatchmakingChannelTest < ActionCable::Channel::TestCase
  setup do
    @user = User.create!(username: "testuser", display_name: "Test User", 
                        date_of_birth: Date.new(2000, 1, 1), skill_level: :beginner, password: "password123")
  end

  test "subscribes and performs join_queue" do
    stub_connection current_user: @user
    subscribe channel: "MatchmakingChannel"
    assert subscription.confirmed?
    
    perform :join_queue
    # Should transmit queued status
    assert_equal "queued", transmissions.last["status"]
  end

  test "performs cancel_queue" do
    stub_connection current_user: @user
    subscribe channel: "MatchmakingChannel"
    
    perform :join_queue
    transmissions.clear
    perform :cancel_queue
    
    # Should transmit cancelled status
    assert_equal "cancelled", transmissions.last["status"]
  end

  test "rejects subscription without current user" do
    stub_connection current_user: nil
    subscribe channel: "MatchmakingChannel"
    assert subscription.rejected?
  end
end
