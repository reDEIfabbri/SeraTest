const yearsContainer = document.querySelector('.years');

let currentPath;
let currentMax;
let imgIndex;
let activeCard = null;

// Photos are numbered 1..currentMax (0.webp is only the card thumbnail).
// dataset values are always strings, so parse the maximum once to keep the arithmetic numeric.
function wrap(i) {
    if (i < 1) return currentMax;
    if (i > currentMax) return 1;
    return i;
}

function photoUrl(i) {
    return currentPath + i + '.webp';
}

function preloadNeighbors() {
    new Image().src = photoUrl(wrap(imgIndex - 1));
    new Image().src = photoUrl(wrap(imgIndex + 1));
}

function showPhoto(i) {
    const picture = document.getElementById('viewerpicture');
    if (!picture) return;
    imgIndex = wrap(i);
    picture.src = photoUrl(imgIndex);
    document.getElementById('viewer-counter').textContent = imgIndex + ' / ' + currentMax;
    preloadNeighbors();
}

function goPicBack() {
    showPhoto(imgIndex - 1);
}

function goPicForth() {
    showPhoto(imgIndex + 1);
}

function closeViewer() {
    const viewer = document.getElementById('viewer');
    if (viewer) viewer.remove();
    if (activeCard) activeCard.removeAttribute('id');
    activeCard = null;
}

function openViewer(card) {
    const thumbnail = card.querySelector('img.thumbnail');
    closeViewer();

    currentPath = thumbnail.dataset.path;
    currentMax = parseInt(thumbnail.dataset.max, 10);
    imgIndex = 1;

    activeCard = card;
    card.id = 'active-year';

    card.insertAdjacentHTML('afterend', `
        <section class="viewer" id="viewer">
            <button type="button" class="prev butt" aria-label="Előző kép">❮</button>
            <img id="viewerpicture" class="viewed-picture" alt="${thumbnail.alt}" src="${photoUrl(imgIndex)}">
            <button type="button" class="next butt" aria-label="Következő kép">❯</button>
            <button type="button" class="viewer-close" aria-label="Bezárás">✕</button>
            <div class="viewer-counter" id="viewer-counter">${imgIndex} / ${currentMax}</div>
        </section>`);

    const viewer = document.getElementById('viewer');
    viewer.querySelector('.prev').addEventListener('click', goPicBack);
    viewer.querySelector('.next').addEventListener('click', goPicForth);
    viewer.querySelector('.viewer-close').addEventListener('click', closeViewer);

    // Touch swipe
    let startX = null;
    viewer.addEventListener('touchstart', (e) => {
        startX = e.changedTouches[0].clientX;
    }, {passive: true});
    viewer.addEventListener('touchend', (e) => {
        if (startX === null) return;
        const dx = e.changedTouches[0].clientX - startX;
        startX = null;
        if (Math.abs(dx) > 40) {
            dx > 0 ? goPicBack() : goPicForth();
        }
    }, {passive: true});

    preloadNeighbors();
    viewer.scrollIntoView({behavior: 'smooth', block: 'center'});
}

// One delegated listener: clicking anywhere on a card (image or title) opens it,
// clicking the active card again closes it.
yearsContainer.addEventListener('click', (event) => {
    const card = event.target.closest('section.year');
    if (!card || !yearsContainer.contains(card)) return;
    if (card === activeCard) {
        closeViewer();
    } else {
        openViewer(card);
    }
});

document.addEventListener('keydown', (event) => {
    if (!document.getElementById('viewerpicture')) return;
    if (event.key === 'ArrowLeft') {
        goPicBack();
    } else if (event.key === 'ArrowRight') {
        goPicForth();
    } else if (event.key === 'Escape') {
        closeViewer();
    }
});
