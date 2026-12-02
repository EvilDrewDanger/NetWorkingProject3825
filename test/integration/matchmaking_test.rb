require "test_helper"

class MatchmakingTest < ActionDispatch::IntegrationTest
  setup do
    @user1 = User.create!(username: "player1", display_name: "Player 1",
                         date_of_birth: Date.new(2000, 1, 1), skill_level: :beginner, password: "password123")
    @user2 = User.create!(username: "player2", display_name: "Player 2",
                         date_of_birth: Date.new(2000, 1, 1), skill_level: :beginner, password: "password123")
    @ip = "2001:db8:#{SecureRandom.hex(2)}:#{SecureRandom.hex(2)}::1"
  end

  teardown do
    SessionsController::LOGIN_RATE_LIMIT_STORE.delete("rate-limit:sessions:#{@ip}")
  end

  test "unauthenticated user is redirected from matchmaking" do
    get matchmaking_path
    assert_redirected_to login_path
  end

  test "authenticated user can access matchmaking page" do
    post login_path, params: { session: { username: "player1", password: "password123" } },
      headers: { "REMOTE_ADDR" => @ip }
    assert_redirected_to root_path
    get matchmaking_path
    assert_response :success
    assert_select "h1", "Find a Match"
  end

  test "find a match button on home page links to matchmaking" do
    post login_path, params: { session: { username: "player1", password: "password123" } },
      headers: { "REMOTE_ADDR" => @ip }
    get root_path
    assert_select "a[href='#{matchmaking_path}']", true
  end
end
