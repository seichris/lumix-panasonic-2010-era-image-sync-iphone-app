const input = document.querySelector('#model')
const list = document.querySelector('#models')
const cards = [...list.children]
const message = document.querySelector('#matches')
const more = document.querySelector('#all-models')
const compact = list.hasAttribute('data-preview')
const normal = s => s.toLowerCase().replace(/[^a-z0-9]/g, '')
function filter() {
  const query = normal(input.value).replace(/^(panasonic)?(lumix)?(dmc|dc)?/, '')
  // GX85 and GX850 are different cameras. Prefer a complete model code.
  const exact = cards.some(card => card.dataset.names.toLowerCase().split(' ').includes(query))
  let total = 0
  for (const card of cards) {
    const match = card.dataset.names.split(' ').some(name => exact ? normal(name) === query : normal(name).includes(query))
    card.hidden = !match || (compact && !query && total >= 5)
    if (match) total++
  }
  message.textContent = query
    ? total ? total + (total === 1 ? ' camera family' : ' camera families') : 'No match. Try the model code on the base of your camera, such as GX85.'
    : ''
  if (more) more.hidden = !!query && !!total
}
input.closest('label').hidden = false
input.addEventListener('input', filter)
window.addEventListener('pageshow', filter)
filter()
