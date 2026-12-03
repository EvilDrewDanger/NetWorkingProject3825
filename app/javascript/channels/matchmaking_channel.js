import consumer from "./consumer"

let matchmakingSubscription = null

function setupCancelButton() {
  console.log("Setting up cancel button handler")
  const cancelButton = document.getElementById('cancel-button')
  
  if (cancelButton) {
    // Remove any existing listeners to prevent duplicates
    const newButton = cancelButton.cloneNode(true)
    cancelButton.parentNode.replaceChild(newButton, cancelButton)
    
    newButton.addEventListener('click', (e) => {
      e.preventDefault()
      console.log("Cancel button clicked")
      
      if (matchmakingSubscription) {
        console.log("Sending cancel_queue to server")
        matchmakingSubscription.perform('cancel_queue')
      } else {
        console.log("No subscription, redirecting to home")
        window.location.href = '/'
      }
    })
  }
}

function initMatchmaking() {
  // Prevent multiple subscriptions to the same channel
  if (matchmakingSubscription) {
    console.log("Matchmaking channel already initialized, skipping")
    return
  }

  console.log("Initializing matchmaking channel")
  
  matchmakingSubscription = consumer.subscriptions.create(
    { channel: "MatchmakingChannel" },
    {
      connected() {
        console.log("Connected to MatchmakingChannel")
        this.perform("join_queue")
      },

      disconnected() {
        console.log("Disconnected from MatchmakingChannel")
        matchmakingSubscription = null
      },

      received(data) {
        console.log("Received from MatchmakingChannel:", data)
        if (data.matched) {
          console.log("Match found! Redirecting to room:", data.room_code)
          window.location.href = `/friend_rooms/${data.room_code}`
        } else if (data.status === "cancelled") {
          console.log("Matchmaking cancelled, redirecting to home")
          window.location.href = "/"
        }
      }
    }
  )

  window.matchmakingSubscription = matchmakingSubscription
  setupCancelButton()
}

function checkAndInit() {
  console.log("Checking for matchmaking page...")
  if (document.querySelector('#matchmaking-status')) {
    console.log("Found matchmaking status element - initializing")
    initMatchmaking()
  }
}

// Listen for Turbo page load events (fires after content is loaded)
document.addEventListener('turbo:load', () => {
  console.log("Turbo load event fired")
  checkAndInit()
})

// Also check on immediate load in case page doesn't use Turbo
document.addEventListener('DOMContentLoaded', () => {
  console.log("DOMContentLoaded event fired")
  checkAndInit()
})

// And check right away if DOM is already loaded
if (document.readyState !== 'loading') {
  console.log("DOM ready on import - checking immediately")
  checkAndInit()
}

window.initMatchmaking = initMatchmaking
