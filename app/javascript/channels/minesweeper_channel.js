import consumer from "./consumer"

console.log('MinesweeperChannel module loaded, consumer:', consumer)

const subscription = consumer.subscriptions.create("MinesweeperChannel", {
  connected() {
    console.log('✅ Connected to MinesweeperChannel')
  },

  disconnected() {
    console.log('❌ Disconnected from MinesweeperChannel')
  },

  received(data) {
    console.log('📨 Received data from MinesweeperChannel:', data)
    // Dispatch a custom event that the Stimulus controller can listen to
    window.dispatchEvent(new CustomEvent('minesweeper:update', { detail: data }))
  }
});

console.log('MinesweeperChannel subscription created:', subscription)
