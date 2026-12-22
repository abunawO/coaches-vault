require "application_system_test_case"

class LessonViewerTest < ApplicationSystemTestCase
  test "navigation stays below the media on desktop and mobile" do
    password = SecureRandom.hex(16)
    coach = User.create!(email: "viewer@example.com", password: password, role: "coach", email_verified_at: Time.current)
    lesson = coach.lessons.build(title: "Training")
    image = lesson.lesson_media.build(kind: :image, position: 0)
    image.image_file.attach(io: StringIO.new(Rails.root.join("public/icon.png").binread), filename: "slide.png")
    19.times do |i|
      lesson.lesson_media.build(kind: :video, position: i + 1, video_url: "https://example.com/video")
    end
    lesson.save!

    visit login_path
    fill_in "email", with: coach.email
    fill_in "password", with: password
    click_button "Log in"
    assert_no_selector ".auth-form"
    visit lesson_path(lesson)
    assert_selector ".lesson-carousel__dot", count: 20
    assert_selector ".lesson-carousel__arrow span", text: "Previous"
    assert_controls_below_media
    assert_selector ".lesson-carousel__dot[aria-current=step]"
    find("button[aria-label='Next step']").click
    assert_selector ".lesson-viewer__counter", text: "Step 2 of 20"
    find("button[aria-label='Previous step']").click
    assert_selector ".lesson-viewer__counter", text: "Step 1 of 20"

    browser = page.driver.browser
    browser.execute_cdp("Emulation.setDeviceMetricsOverride",
      width: 375, height: 812, deviceScaleFactor: 1, mobile: true)
    assert_no_selector ".lesson-carousel__arrow span"
    assert_controls_below_media
    assert page.evaluate_script("document.querySelector('.lesson-carousel__dots').getBoundingClientRect().right <= window.innerWidth")

    browser.execute_cdp("Emulation.setTouchEmulationEnabled", enabled: true)
    page.execute_script("document.querySelector('.lesson-carousel__frame').scrollIntoView({block: 'center', behavior: 'instant'})")
    y = page.evaluate_script("document.querySelector('.lesson-carousel__frame').getBoundingClientRect().top + 100")
    browser.execute_cdp("Input.dispatchTouchEvent", type: "touchStart", touchPoints: [ { x: 250, y: y } ])
    browser.execute_cdp("Input.dispatchTouchEvent", type: "touchMove", touchPoints: [ { x: 100, y: y } ])
    browser.execute_cdp("Input.dispatchTouchEvent", type: "touchEnd", touchPoints: [])
    assert_selector ".lesson-viewer__counter", text: "Step 2 of 20"
    assert_no_selector "dialog[open]"
    find("button[aria-label='Previous step']").click
    assert_selector ".lesson-viewer__counter", text: "Step 1 of 20"
    browser.execute_cdp("Input.dispatchTouchEvent", type: "touchStart", touchPoints: [ { x: 180, y: y } ])
    browser.execute_cdp("Input.dispatchTouchEvent", type: "touchEnd", touchPoints: [])
    assert_selector "dialog[open] img"
    find_button("Zoom in").click
    assert_selector "dialog img.is-zoomed"
    find_button("Fit image").click
    assert_no_selector "dialog img.is-zoomed"
    find_button("Close").click
    assert_no_selector "dialog[open]"
    find("button[aria-label='Go to step 20']").click
    assert_selector ".lesson-viewer__counter", text: "Step 20 of 20"
    find("button[aria-label='Next step']").click
    assert_selector ".lesson-viewer__counter", text: "Step 1 of 20"
  ensure
    # Discard mobile emulation before other system tests run.
    page.driver.quit
  end

  private

  def assert_controls_below_media
    assert page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll(".lesson-carousel__arrow")).every(button =>
        button.getBoundingClientRect().top >= document.querySelector(".lesson-carousel__frame").getBoundingClientRect().bottom)
    JS
  end
end
