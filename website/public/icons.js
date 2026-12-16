const search = document.querySelector('#icon-query')
const families = [...document.querySelectorAll('.finishes')]
const preview = document.querySelector('.icon-preview')
const catalog = document.querySelector('.catalog')
const results = document.querySelector('#icon-results')
const names = group => group.dataset.models.toLowerCase().split(' ')
const codes = new Set(families.flatMap(names))

function filterIcons() {
  const terms = search.value.toLowerCase().replace(/\b(?:panasonic|lumix|dmc|dc)\b/g, ' ').match(/[a-z0-9]+/g) || []
  let count = 0
  for (const group of families) {
    const models = names(group)
    let visible = false
    for (const item of group.querySelectorAll('li')) {
      const title = item.querySelector('button').dataset.icon.toLowerCase()
      item.hidden = !terms.every(term => codes.has(term) ? models.includes(term) :
        title.includes(term) || models.some(model => model.includes(term)))
      if (!item.hidden) { visible = true; count++ }
    }
    group.hidden = !visible
  }
  results.textContent = !terms.length ? '' : count ?
    count + (count === 1 ? ' icon' : ' icons') : 'No matching icon. Try a shorter camera code or another color.'
}

function selectIcon(button) {
  catalog.querySelector('[aria-pressed="true"]').setAttribute('aria-pressed','false')
  button.setAttribute('aria-pressed','true')
  const image = button.querySelector('img')
  const display = preview.querySelector('img')
  display.src = image.src
  display.alt = image.alt
  preview.querySelector('figcaption').textContent = button.dataset.icon
}

catalog.addEventListener('click', event => {
  const button = event.target.closest('button[data-icon]')
  if (!button) return
  selectIcon(button)
  if (preview.getBoundingClientRect().top < 0) preview.scrollIntoView({ block: 'center' })
})
function fromCamera() {
  const family = families.find(group => group.id === location.hash.slice(1))
  if (family) {
    search.value = ''
    filterIcons()
    selectIcon(family.querySelector('button'))
  }
}
search.closest('label').hidden = false
search.addEventListener('input', filterIcons)
window.addEventListener('pageshow', filterIcons)
window.addEventListener('hashchange', fromCamera)
fromCamera()
