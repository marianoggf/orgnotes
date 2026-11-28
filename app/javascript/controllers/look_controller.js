import { Controller } from "@hotwired/stimulus"

// The logo or cover editor's choices: a colour, or an image. The preview shows what's picked. A colour sends an
// empty image, so saving it lets go of the one there was; the image sends the file picked, if any. The logo's
// initials show in the preview as they're written, over the image too; blank, the name's, unless there's an image.
export default class extends Controller {
  static targets = [ "preview", "image", "remove", "file", "initials" ]

  colour({ target }) {
    this.previewTarget.style.cssText = target.closest("label").style.cssText
    this.previewTarget.classList.remove("has-image")
    this.removeTarget.disabled = false
    this.fileTarget.disabled = true
    this.letters()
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

  letters() {
    if (!this.hasInitialsTarget) return
    const { value, placeholder } = this.initialsTarget
    const image = this.previewTarget.classList.contains("has-image")
    this.previewTarget.textContent = value.trim() || (image ? "" : placeholder)
  }

  show(image) {
    if (!image) return
    this.previewTarget.style.setProperty("--img", image)
    this.previewTarget.classList.add("has-image")
    this.letters()
  }
}
