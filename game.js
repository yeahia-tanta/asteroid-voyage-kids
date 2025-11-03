// Game State
const gameState = {
    currentAsteroid: null,
    unlockedAsteroids: [0], // First asteroid is unlocked by default
    completedAsteroids: [],
    currentQuizIndex: 0,
    quizCorrectAnswers: 0,
    memoryMoves: 0,
    memoryPairs: 0
};

// Asteroid Data with Educational Facts
const asteroids = [
    {
        name: "Ceres",
        icon: "🌑",
        description: "The largest object in the asteroid belt",
        facts: [
            "Ceres is so big, it's classified as a dwarf planet!",
            "It contains about one-third of the asteroid belt's total mass",
            "NASA's Dawn spacecraft visited Ceres in 2015",
            "Scientists discovered bright spots that might be salt deposits"
        ],
        stats: [
            { label: "Diameter", value: "940 km" },
            { label: "Discovery", value: "1801" },
            { label: "Orbit Period", value: "4.6 years" }
        ],
        quiz: [
            {
                question: "What makes Ceres special in the asteroid belt?",
                options: [
                    "It's the largest object",
                    "It's the smallest object",
                    "It's the fastest object",
                    "It's the newest object"
                ],
                correct: 0
            },
            {
                question: "When was Ceres discovered?",
                options: ["1701", "1801", "1901", "2001"],
                correct: 1
            },
            {
                question: "Which spacecraft visited Ceres?",
                options: ["Voyager", "Dawn", "Cassini", "Pioneer"],
                correct: 1
            }
        ]
    },
    {
        name: "Vesta",
        icon: "🪨",
        description: "The brightest asteroid visible from Earth",
        facts: [
            "Vesta is the second-largest asteroid in the belt",
            "You can sometimes see it with just your eyes from Earth!",
            "It has a giant crater from an ancient collision",
            "Vesta has mountains taller than Earth's Mount Everest"
        ],
        stats: [
            { label: "Diameter", value: "525 km" },
            { label: "Discovery", value: "1807" },
            { label: "Orbit Period", value: "3.6 years" }
        ],
        quiz: [
            {
                question: "What makes Vesta special for observers on Earth?",
                options: [
                    "It's the closest",
                    "It's the brightest",
                    "It's the largest",
                    "It's the reddest"
                ],
                correct: 1
            },
            {
                question: "What notable feature does Vesta have?",
                options: [
                    "A giant crater",
                    "Ice rings",
                    "Active volcanoes",
                    "An atmosphere"
                ],
                correct: 0
            },
            {
                question: "How does Vesta compare to Mount Everest?",
                options: [
                    "It's smaller",
                    "It has taller mountains",
                    "It's the same height",
                    "It has no mountains"
                ],
                correct: 1
            }
        ]
    },
    {
        name: "Pallas",
        icon: "⚪",
        description: "An asteroid with an unusual tilted orbit",
        facts: [
            "Pallas is the third-largest asteroid",
            "Its orbit is tilted more than any other large asteroid",
            "Named after the Greek goddess of wisdom",
            "It might have water ice beneath its surface"
        ],
        stats: [
            { label: "Diameter", value: "512 km" },
            { label: "Discovery", value: "1802" },
            { label: "Orbit Period", value: "4.6 years" }
        ],
        quiz: [
            {
                question: "What is unique about Pallas's orbit?",
                options: [
                    "It's circular",
                    "It's very tilted",
                    "It's the fastest",
                    "It's the slowest"
                ],
                correct: 1
            },
            {
                question: "Who is Pallas named after?",
                options: [
                    "A Roman emperor",
                    "A famous astronomer",
                    "The Greek goddess of wisdom",
                    "A space explorer"
                ],
                correct: 2
            },
            {
                question: "What might be found beneath Pallas's surface?",
                options: ["Gold", "Oil", "Water ice", "Diamonds"],
                correct: 2
            }
        ]
    },
    {
        name: "Hygiea",
        icon: "🔵",
        description: "The fourth-largest asteroid, nearly spherical",
        facts: [
            "Hygiea is the fourth-largest asteroid in the belt",
            "It's almost perfectly round, like a small planet",
            "Named after the Greek goddess of health",
            "It's the smallest known spherical asteroid"
        ],
        stats: [
            { label: "Diameter", value: "434 km" },
            { label: "Discovery", value: "1849" },
            { label: "Orbit Period", value: "5.6 years" }
        ],
        quiz: [
            {
                question: "What is special about Hygiea's shape?",
                options: [
                    "It's a perfect cube",
                    "It's nearly spherical",
                    "It's flat like a disk",
                    "It's shaped like a star"
                ],
                correct: 1
            },
            {
                question: "What does the name Hygiea relate to?",
                options: ["War", "Health", "Wisdom", "Beauty"],
                correct: 1
            },
            {
                question: "How does Hygiea rank in size?",
                options: [
                    "First-largest",
                    "Second-largest",
                    "Third-largest",
                    "Fourth-largest"
                ],
                correct: 3
            }
        ]
    },
    {
        name: "Eros",
        icon: "🥔",
        description: "A potato-shaped near-Earth asteroid",
        facts: [
            "Eros was the first asteroid to be orbited by a spacecraft",
            "It's shaped like a potato, not round!",
            "The NEAR Shoemaker probe even landed on it in 2001",
            "Eros passes closer to Earth than most asteroids"
        ],
        stats: [
            { label: "Length", value: "34 km" },
            { label: "Discovery", value: "1898" },
            { label: "Orbit Period", value: "1.76 years" }
        ],
        quiz: [
            {
                question: "What shape is Eros?",
                options: [
                    "Perfectly round",
                    "Potato-shaped",
                    "Square",
                    "Triangular"
                ],
                correct: 1
            },
            {
                question: "Which spacecraft landed on Eros?",
                options: [
                    "Apollo 11",
                    "NEAR Shoemaker",
                    "Voyager 1",
                    "Hubble"
                ],
                correct: 1
            },
            {
                question: "What was special about Eros in space exploration?",
                options: [
                    "First asteroid discovered",
                    "First asteroid to be orbited by spacecraft",
                    "Largest asteroid",
                    "Fastest asteroid"
                ],
                correct: 1
            }
        ]
    },
    {
        name: "Psyche",
        icon: "✨",
        description: "A metallic asteroid made mostly of iron and nickel",
        facts: [
            "Psyche is made mostly of metal, not rock!",
            "Scientists think it might be the core of an ancient planet",
            "NASA is planning a mission to visit Psyche",
            "If we could mine it, it would be worth trillions of dollars"
        ],
        stats: [
            { label: "Diameter", value: "226 km" },
            { label: "Discovery", value: "1852" },
            { label: "Orbit Period", value: "5 years" }
        ],
        quiz: [
            {
                question: "What is Psyche mainly made of?",
                options: ["Ice", "Rock", "Metal", "Gas"],
                correct: 2
            },
            {
                question: "What do scientists think Psyche might be?",
                options: [
                    "A comet",
                    "An ancient planet's core",
                    "A moon",
                    "A spaceship"
                ],
                correct: 1
            },
            {
                question: "Why is Psyche valuable?",
                options: [
                    "It has water",
                    "It's beautiful",
                    "It contains precious metals",
                    "It's very old"
                ],
                correct: 2
            }
        ]
    }
];

// Memory Game Data
const memorySymbols = ["🌟", "🚀", "🌙", "⭐", "🪐", "☄️"];

// Screen Navigation
function showScreen(screenId) {
    document.querySelectorAll('.screen').forEach(screen => {
        screen.classList.remove('active');
    });
    document.getElementById(screenId).classList.add('active');
}

function showWelcome() {
    showScreen('welcome-screen');
}

function startGame() {
    showMap();
}

function showMap() {
    showScreen('map-screen');
    renderAsteroidMap();
    updateProgress();
}

function showAsteroidInfo(index) {
    if (!gameState.unlockedAsteroids.includes(index)) {
        return; // Can't access locked asteroids
    }
    
    gameState.currentAsteroid = index;
    const asteroid = asteroids[index];
    
    document.getElementById('asteroid-name').textContent = asteroid.name;
    document.getElementById('asteroid-visual').textContent = asteroid.icon;
    
    // Display facts
    const factsList = document.getElementById('asteroid-facts');
    factsList.innerHTML = '';
    asteroid.facts.forEach(fact => {
        const li = document.createElement('li');
        li.textContent = fact;
        factsList.appendChild(li);
    });
    
    // Display stats
    const statsSection = document.getElementById('asteroid-stats');
    statsSection.innerHTML = '';
    asteroid.stats.forEach(stat => {
        const statDiv = document.createElement('div');
        statDiv.className = 'stat-item';
        statDiv.innerHTML = `
            <div class="stat-label">${stat.label}</div>
            <div class="stat-value">${stat.value}</div>
        `;
        statsSection.appendChild(statDiv);
    });
    
    // Update button based on completion status
    const playBtn = document.getElementById('play-btn');
    if (gameState.completedAsteroids.includes(index)) {
        playBtn.textContent = 'Play Again';
    } else {
        playBtn.textContent = 'Play Mini-Game';
    }
    
    showScreen('info-screen');
}

function renderAsteroidMap() {
    const map = document.getElementById('asteroid-map');
    map.innerHTML = '';
    
    asteroids.forEach((asteroid, index) => {
        const item = document.createElement('div');
        item.className = 'asteroid-item';
        
        const isUnlocked = gameState.unlockedAsteroids.includes(index);
        const isCompleted = gameState.completedAsteroids.includes(index);
        
        if (!isUnlocked) {
            item.classList.add('locked');
        }
        
        item.innerHTML = `
            <div class="asteroid-icon">${asteroid.icon}</div>
            <h3>${asteroid.name}</h3>
            <p>${asteroid.description}</p>
            ${!isUnlocked ? '<div class="lock-icon">🔒</div>' : ''}
            ${isCompleted ? '<div class="completed-badge">✓ Completed</div>' : ''}
        `;
        
        if (isUnlocked) {
            item.onclick = () => showAsteroidInfo(index);
        }
        
        map.appendChild(item);
    });
}

function updateProgress() {
    const completed = gameState.completedAsteroids.length;
    const total = asteroids.length;
    const percentage = (completed / total) * 100;
    
    document.getElementById('progress-fill').style.width = percentage + '%';
    document.getElementById('progress-text').textContent = `${completed}/${total} Asteroids Explored`;
}

// Mini-Game Selection
function startMinigame() {
    // Alternate between quiz and memory game
    const currentIndex = gameState.currentAsteroid;
    if (currentIndex % 2 === 0) {
        startQuiz();
    } else {
        startMemoryGame();
    }
}

// Quiz Game
function startQuiz() {
    gameState.currentQuizIndex = 0;
    gameState.quizCorrectAnswers = 0;
    showQuizQuestion();
    showScreen('quiz-screen');
}

function showQuizQuestion() {
    const asteroid = asteroids[gameState.currentAsteroid];
    const quiz = asteroid.quiz[gameState.currentQuizIndex];
    
    document.getElementById('question-text').textContent = quiz.question;
    document.getElementById('quiz-feedback').classList.remove('show');
    
    const optionsContainer = document.getElementById('quiz-options');
    optionsContainer.innerHTML = '';
    
    quiz.options.forEach((option, index) => {
        const optionDiv = document.createElement('div');
        optionDiv.className = 'quiz-option';
        optionDiv.textContent = option;
        optionDiv.onclick = () => checkAnswer(index);
        optionsContainer.appendChild(optionDiv);
    });
}

function checkAnswer(selectedIndex) {
    const asteroid = asteroids[gameState.currentAsteroid];
    const quiz = asteroid.quiz[gameState.currentQuizIndex];
    const options = document.querySelectorAll('.quiz-option');
    
    // Disable further clicks
    options.forEach(opt => opt.onclick = null);
    
    const feedback = document.getElementById('quiz-feedback');
    
    if (selectedIndex === quiz.correct) {
        options[selectedIndex].classList.add('correct');
        gameState.quizCorrectAnswers++;
        feedback.textContent = '🌟 Correct! Well done!';
        feedback.style.background = 'rgba(34, 197, 94, 0.3)';
    } else {
        options[selectedIndex].classList.add('incorrect');
        options[quiz.correct].classList.add('correct');
        feedback.textContent = '❌ Not quite right. The correct answer is highlighted!';
        feedback.style.background = 'rgba(239, 68, 68, 0.3)';
    }
    
    feedback.classList.add('show');
    
    // Move to next question or complete
    setTimeout(() => {
        gameState.currentQuizIndex++;
        if (gameState.currentQuizIndex < asteroid.quiz.length) {
            showQuizQuestion();
        } else {
            completeMinigame();
        }
    }, 2000);
}

// Memory Game
function startMemoryGame() {
    gameState.memoryMoves = 0;
    gameState.memoryPairs = 0;
    
    document.getElementById('moves-count').textContent = '0';
    document.getElementById('pairs-count').textContent = '0/6';
    
    const grid = document.getElementById('memory-grid');
    grid.innerHTML = '';
    
    // Create pairs and shuffle
    const cards = [...memorySymbols, ...memorySymbols];
    shuffleArray(cards);
    
    cards.forEach((symbol, index) => {
        const card = document.createElement('div');
        card.className = 'memory-card';
        card.dataset.index = index;
        card.dataset.symbol = symbol;
        card.innerHTML = `
            <div class="card-front">?</div>
            <div class="card-back">${symbol}</div>
        `;
        card.onclick = () => flipCard(card);
        grid.appendChild(card);
    });
    
    showScreen('memory-screen');
}

let flippedCards = [];
let canFlip = true;

function flipCard(card) {
    if (!canFlip || card.classList.contains('flipped') || card.classList.contains('matched')) {
        return;
    }
    
    card.classList.add('flipped');
    flippedCards.push(card);
    
    if (flippedCards.length === 2) {
        canFlip = false;
        gameState.memoryMoves++;
        document.getElementById('moves-count').textContent = gameState.memoryMoves;
        
        const [card1, card2] = flippedCards;
        
        if (card1.dataset.symbol === card2.dataset.symbol) {
            // Match found
            setTimeout(() => {
                card1.classList.add('matched');
                card2.classList.add('matched');
                gameState.memoryPairs++;
                document.getElementById('pairs-count').textContent = `${gameState.memoryPairs}/6`;
                
                flippedCards = [];
                canFlip = true;
                
                if (gameState.memoryPairs === 6) {
                    setTimeout(completeMinigame, 500);
                }
            }, 500);
        } else {
            // No match
            setTimeout(() => {
                card1.classList.remove('flipped');
                card2.classList.remove('flipped');
                flippedCards = [];
                canFlip = true;
            }, 1000);
        }
    }
}

function shuffleArray(array) {
    for (let i = array.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        [array[i], array[j]] = [array[j], array[i]];
    }
}

// Complete Mini-Game
function completeMinigame() {
    const currentIndex = gameState.currentAsteroid;
    
    // Mark asteroid as completed
    if (!gameState.completedAsteroids.includes(currentIndex)) {
        gameState.completedAsteroids.push(currentIndex);
        
        // Unlock next asteroid
        if (currentIndex + 1 < asteroids.length && !gameState.unlockedAsteroids.includes(currentIndex + 1)) {
            gameState.unlockedAsteroids.push(currentIndex + 1);
        }
    }
    
    const asteroid = asteroids[currentIndex];
    let message = `You've successfully explored ${asteroid.name}! `;
    
    if (currentIndex + 1 < asteroids.length) {
        message += `A new asteroid has been unlocked: ${asteroids[currentIndex + 1].name}!`;
    } else {
        message += `Congratulations! You've explored all asteroids in the belt! 🎉`;
    }
    
    document.getElementById('success-message').textContent = message;
    showScreen('success-screen');
}

// Initialize game
document.addEventListener('DOMContentLoaded', () => {
    showWelcome();
});
