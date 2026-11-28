import { Controller } from "@hotwired/stimulus"

// The logo or cover editor's choices: a colour, or an image. The preview shows what's picked. A colour sends an
// empty image, so saving it lets go of the one there was; the image sends the file picked, if any. The logo's
// initials, and their colour, show in the preview as they're picked.
export default class extends Controller {
  static targets = [ "preview", "image", "remove", "file", "letters" ]

  colour({ target }) {
    this.previewTarget.style.cssText = target.closest("label").style.cssText
    this.previewTarget.classList.remove("has-image")
    this.removeTarget.disabled = false
    this.fileTarget.disabled = true
    this.paint()
  }

  image() {
    this.removeTarget.disabled = true
    this.fileTarget.disabled = false
    this.show(this.imageTarget.closest("label").style.getPropertyValue("--img"))
  }

  picked() {
    const [ file ] = this.fileTarget.files
    if (!file) return
    const url = `url('${URL.createObjectURL(file)}')`
    this.imageTarget.checked = true
    this.imageTarget.closest("label").style.setProperty("--img", url)
    this.image()
  }

  letters({ target }) {
    this.previewTarget.textContent = target.value.trim()
  }

  // The initials' colour picked, or none for the one that goes with the look.
  paint() {
    const picked = this.lettersTargets.find(label => label.querySelector(":checked"))
    for (const property of [ "--i-fg", "--i-shadow" ]) {
      this.previewTarget.style.setProperty(property, picked?.style.getPropertyValue(property) ?? "")
    }
  }

  show(image) {
    if (!image) return
    this.previewTarget.style.setProperty("--img", image)
    this.previewTarget.classList.add("has-image")
  }
}
