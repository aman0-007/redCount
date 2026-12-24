import {nextDonation, questions, waitingDays} from "./blood.js";

/** The app's four questions, and the date of the next donation. */
export function startCheck(root) {
  const quiz = root.querySelector(".quiz");
  let step = 0;
  let risk = false;

  function render(focus) {
    const done = step === questions.length;
    const {text, items} = questions[step] ?? {};
    quiz.innerHTML = `<div class="quiz-steps" aria-hidden="true">${questions.map((_, i) =>
      `<i class="${i < step ? "is-done" : i === step ? "is-now" : ""}"></i>`).join("")}</div>
      ${done ? `<h3 tabindex="-1">${risk ? "Not right now" : "You can apply to donate"}</h3>
        <p>${risk ? "One of your answers means that you should wait or ask a doctor first. You can still help by sharing a request." :
          "The hospital asks more questions and decides on the day."}</p>
        <button class="button is-line" data-answer="again">Start again</button>` :
      `<small>Question ${step + 1} of ${questions.length}</small><h3 tabindex="-1">${text}</h3>
        ${items ? `<ul class="tags">${items.map((item) => `<li>${item}</li>`).join("")}</ul>` : ""}
        <div class="quiz-buttons"><button class="button is-line" data-answer="yes">Yes</button>
        <button class="button is-line" data-answer="no">No</button></div>`}`;
    if (focus) quiz.querySelector("h3").focus({preventScroll: true});
  }

  quiz.addEventListener("click", ({target}) => {
    const {answer} = target.dataset;
    if (!answer) return;
    if (answer === "again") {
      step = 0;
      risk = false;
    } else {
      risk ||= answer === "yes";
      step++;
    }
    render(true);
  });
  render();

  const form = root.querySelector(".next");
  const result = form.querySelector("output");
  const today = new Date().toLocaleDateString("en-CA");
  form.last.max = today;
  form.addEventListener("input", () => {
    if (!form.last.value || !form.last.validity.valid) return (result.textContent = "Choose a date in the past.");
    const next = nextDonation(form.last.value, form.gender.value);
    const days = Math.round((new Date(next) - new Date(today)) / 864e5);
    const shown = new Date(`${next}T00:00:00Z`)
      .toLocaleDateString("en-GB", {day: "numeric", month: "long", year: "numeric", timeZone: "UTC"});
    result.textContent = days <= 0 ? "You have waited long enough. You can donate again now." :
      `From ${shown}. That is in ${days} ${days === 1 ? "day" : "days"}; the wait is ${waitingDays(form.gender.value)} days.`;
  });
}
