// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import { Turbo } from "@hotwired/turbo-rails"
import "controllers"

// A form with data-turbo-confirm asks in the app's modal (shared/confirm) before it's sent, with the form's own title
// and button when it gives them, its message styled when it comes so (its own copy), as a warning when it says so. A page without the modal asks the browser.
Turbo.config.forms.confirm = (message, form) => {
  const dialog = document.getElementById("confirm-modal")
  if (!dialog) return Promise.resolve(window.confirm(message))

  const title = dialog.querySelector(".modal-title")
  const yes = dialog.querySelector(".confirm-yes")
  title.dataset.default ??= title.textContent
  title.textContent = form.dataset.confirmTitle || title.dataset.default
  yes.textContent = form.dataset.confirmButton || yes.dataset.default
  const text = dialog.querySelector(".confirm-message")
  if (form.dataset.confirmHtml) {
    text.innerHTML = form.dataset.confirmHtml
  } else {
    text.replaceChildren(Object.assign(document.createElement("p"), { textContent: message }))
  }
  dialog.classList.toggle("warning", form.dataset.confirmTone === "warning")
  dialog.returnValue = ""

  return new Promise(resolve => {
    dialog.addEventListener("close", () => resolve(dialog.returnValue === "yes"), { once: true })
    dialog.showModal()
  })
}
