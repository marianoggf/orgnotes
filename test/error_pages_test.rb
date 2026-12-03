require "test_helper"

# The pages Rails shows on its own when something fails (public/), which the family sees as they are: in Spanish,
# with a way back to the start.
class ErrorPagesTest < ActiveSupport::TestCase
  test "every error page is in Spanish and leads back to the start" do
    pages = Dir[Rails.root.join("public/{400,404,406-unsupported-browser,422,500}.html")]
    assert_equal 5, pages.size

    pages.each do |page|
      html = File.read(page)
      assert_includes html, %(<html lang="es">), page
      assert_includes html, %(<a href="/">Volver al inicio</a>), page
    end
  end
end
