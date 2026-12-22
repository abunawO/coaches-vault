require "test_helper"

class LessonTest < ActiveSupport::TestCase
  test "allows 20 slides and rejects a 21st unless a slide is removed" do
    coach = User.new(email: "coach@example.com", password: "password", role: "coach")
    lesson = Lesson.new(title: "Practice", coach: coach)
    20.times { lesson.lesson_media.build(kind: :video, video_url: "https://example.com/video") }
    assert lesson.valid?, lesson.errors.full_messages.to_sentence

    lesson.lesson_media.build(kind: :video, video_url: "https://example.com/extra")
    assert_not lesson.valid?
    assert_includes lesson.errors[:base], "You can add up to 20 slides per lesson."

    lesson.lesson_media.first.mark_for_destruction
    assert lesson.valid?, lesson.errors.full_messages.to_sentence
  end
end
