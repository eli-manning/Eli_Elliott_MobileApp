(() => {
  const badges = document.querySelectorAll(
    '.outcomes .outcome-badge[data-outcome], tbody .outcome-badge[data-outcome]'
  );
  const featureRows = document.querySelectorAll('.feature-row');
  let activeOutcome = null;

  const clearHighlights = () => {
    featureRows.forEach((row) => row.classList.remove('feature-highlight'));
    badges.forEach((badge) => badge.classList.remove('active'));
  };

  const highlightOutcome = (outcome) => {
    featureRows.forEach((row) => {
      const outcomes = row.dataset.outcomes.split(' ');
      row.classList.toggle('feature-highlight', outcomes.includes(outcome));
    });
    badges.forEach((badge) => {
      badge.classList.toggle('active', badge.dataset.outcome === outcome);
    });
  };

  badges.forEach((badge) => {
    badge.addEventListener('click', () => {
      const outcome = badge.dataset.outcome;
      if (!outcome) return;

      if (activeOutcome === outcome) {
        activeOutcome = null;
        clearHighlights();
      } else {
        activeOutcome = outcome;
        highlightOutcome(outcome);
      }
    });
  });
})();
