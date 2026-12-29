
class SpeakingChallengeDay {
  final int day;
  final String title;
  final String task;
  final String instruction;
  final int targetMinutes;

  const SpeakingChallengeDay({
    required this.day,
    required this.title,
    required this.task,
    required this.instruction,
    required this.targetMinutes,
  });
}

class SpeakingChallengeData {
  static const List<SpeakingChallengeDay> days = [
    SpeakingChallengeDay(
      day: 1,
      title: 'Introduce Yourself',
      task: 'Talk about yourself.',
      instruction: 'Introduce yourself, your name, education, interests and goals.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 2,
      title: 'Your Daily Routine',
      task: 'Describe your typical day.',
      instruction: 'Explain what you do from the time you wake up until bedtime.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 3,
      title: 'Your Family',
      task: 'Talk about your family.',
      instruction: 'Describe your family members and what you enjoy doing together.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 4,
      title: 'Favourite Food',
      task: 'Describe a favourite meal.',
      instruction: 'Talk about your favourite food, its taste and why you like it.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 5,
      title: 'Your Hobbies',
      task: 'Talk about your interests.',
      instruction: 'Explain your hobbies and how you spend your free time.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 6,
      title: 'Your Best Friend',
      task: 'Describe someone special.',
      instruction: 'Talk about your best friend, their qualities and a memorable experience.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 7,
      title: 'Morning Routine',
      task: 'Explain your morning habits.',
      instruction: 'Describe your morning routine and how it helps you prepare for the day.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 8,
      title: 'Your City',
      task: 'Describe where you live.',
      instruction: 'Talk about your city, its famous places, food and culture.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 9,
      title: 'A Memorable Day',
      task: 'Share a special memory.',
      instruction: 'Describe a memorable day and explain why it was important to you.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 10,
      title: 'Your Goals',
      task: 'Talk about your ambitions.',
      instruction: 'Explain your short-term and long-term goals and how you plan to achieve them.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 11,
      title: 'Favourite Movie',
      task: 'Describe a movie you enjoy.',
      instruction: 'Talk about the story, characters and lessons from your favourite movie.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 12,
      title: 'A Book or Story',
      task: 'Share a story you remember.',
      instruction: 'Describe a book or story you enjoyed and what you learned from it.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 13,
      title: 'Your Favourite Dish',
      task: 'Explain how to prepare a dish.',
      instruction: 'Describe the ingredients and steps involved in preparing your favourite dish.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 14,
      title: 'Dream Travel Destination',
      task: 'Talk about a place you want to visit.',
      instruction: 'Describe the destination, why you want to visit and what you would do there.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 15,
      title: 'Your Strengths',
      task: 'Talk about your positive qualities.',
      instruction: 'Explain three personal strengths and give examples of how you use them.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 16,
      title: 'A Challenge You Overcame',
      task: 'Share an experience.',
      instruction: 'Describe a difficult situation, how you handled it and what you learned.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 17,
      title: 'Education or Work',
      task: 'Describe your learning or career.',
      instruction: 'Talk about your education, work experience, skills and interests.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 18,
      title: 'Social Media',
      task: 'Share your opinion.',
      instruction: 'Explain the advantages and disadvantages of social media.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 19,
      title: 'Someone You Admire',
      task: 'Talk about an inspiring person.',
      instruction: 'Describe someone you admire and explain which qualities inspire you.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 20,
      title: 'A Recent Achievement',
      task: 'Celebrate your progress.',
      instruction: 'Talk about something you achieved recently and how you accomplished it.',
      targetMinutes: 1,
    ),
    SpeakingChallengeDay(
      day: 21,
      title: 'Problem and Solution',
      task: 'Explain how you solve problems.',
      instruction: 'Describe a common problem and explain practical steps to solve it.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 22,
      title: 'Advice for a New Student',
      task: 'Give helpful advice.',
      instruction: 'Imagine meeting a new student. Share useful advice about learning and confidence.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 23,
      title: 'Your Dream Job',
      task: 'Describe your ideal career.',
      instruction: 'Explain your dream job, required skills and why this career interests you.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 24,
      title: 'Technology in Daily Life',
      task: 'Discuss technology.',
      instruction: 'Explain how technology helps people in education, work and everyday activities.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 25,
      title: 'Short Presentation',
      task: 'Present a topic confidently.',
      instruction: 'Choose a topic you know well. Introduce it, explain three main points and conclude.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 26,
      title: 'A Recent News Story',
      task: 'Summarise a news story.',
      instruction: 'Choose a recent, non-sensitive news story. Explain what happened and why it matters.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 27,
      title: 'A Skill You Want to Learn',
      task: 'Discuss personal growth.',
      instruction: 'Describe a skill you want to learn, why it matters and how you will practise.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 28,
      title: 'Your Future Plans',
      task: 'Talk about your future.',
      instruction: 'Describe where you see yourself in five years and the steps you will take.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 29,
      title: 'Why Confidence Matters',
      task: 'Explain the importance of confidence.',
      instruction: 'Talk about how confidence helps in communication, education and career growth.',
      targetMinutes: 2,
    ),
    SpeakingChallengeDay(
      day: 30,
      title: 'Final Speaking Challenge',
      task: 'Give a confident self-introduction.',
      instruction: 'Speak for 2–3 minutes about yourself, your skills, achievements, goals and how your English has improved.',
      targetMinutes: 3,
    ),
  ];
}
