// ============================================
// Spritesheet Viewer — Lógica principal
// ============================================

(function () {
    'use strict';

    // --- DOM refs ---
    const dropZone = document.getElementById('drop-zone');
    const fileInput = document.getElementById('file-input');
    const uploadSection = document.getElementById('upload-section');
    const previewSection = document.getElementById('preview-section');
    const spritesheetCanvas = document.getElementById('spritesheet-canvas');
    const animationCanvas = document.getElementById('animation-canvas');
    const fpsSlider = document.getElementById('fps-slider');
    const fpsValue = document.getElementById('fps-value');
    const scaleSlider = document.getElementById('scale-slider');
    const scaleValue = document.getElementById('scale-value');
    const btnReload = document.getElementById('btn-reload');
    const frameHighlight = document.getElementById('frame-highlight');

    // Info elements
    const infoDimensions = document.getElementById('info-dimensions');
    const infoFrameSize = document.getElementById('info-frame-size');
    const infoNumFrames = document.getElementById('info-num-frames');
    const infoCurrentFrame = document.getElementById('info-current-frame');

    // Advice
    const adviceBar = document.getElementById('advice-bar');
    const adviceText = document.getElementById('advice-text');

    // --- State ---
    let spriteImage = null;
    let frameSize = 0;
    let numFrames = 0;
    let currentFrame = 0;
    let fps = 8;
    let scale = 4;
    let animationId = null;
    let lastFrameTime = 0;

    // --- File Upload ---
    dropZone.addEventListener('click', () => fileInput.click());

    dropZone.addEventListener('dragover', (e) => {
        e.preventDefault();
        dropZone.classList.add('drag-over');
    });

    dropZone.addEventListener('dragleave', () => {
        dropZone.classList.remove('drag-over');
    });

    dropZone.addEventListener('drop', (e) => {
        e.preventDefault();
        dropZone.classList.remove('drag-over');
        const file = e.dataTransfer.files[0];
        if (file) handleFile(file);
    });

    fileInput.addEventListener('change', (e) => {
        const file = e.target.files[0];
        if (file) handleFile(file);
    });

    // --- Handle File ---
    function handleFile(file) {
        if (!file.type.startsWith('image/')) {
            showAdvice('⚠️ Por favor, selecciona un archivo de imagen (.png).');
            return;
        }

        const reader = new FileReader();
        reader.onload = (e) => {
            const img = new Image();
            img.onload = () => {
                spriteImage = img;
                analyzeSpritesheet();
                showPreview();
                startAnimation();
            };
            img.src = e.target.result;
        };
        reader.readAsDataURL(file);
    }

    // --- Analyze Spritesheet ---
    function analyzeSpritesheet() {
        const w = spriteImage.width;
        const h = spriteImage.height;

        // Assume square frames: frame size = height of image
        frameSize = h;
        numFrames = Math.floor(w / frameSize);

        // Edge case: if numFrames is 0, treat entire image as 1 frame
        if (numFrames === 0) {
            frameSize = w;
            numFrames = 1;
        }

        // Update info
        infoDimensions.textContent = `${w} × ${h} px`;
        infoFrameSize.textContent = `${frameSize} × ${frameSize} px`;
        infoNumFrames.textContent = numFrames;

        // Advice
        hideAdvice();
        if (h > w) {
            showAdvice('Tu imagen es más alta que ancha. Los spritesheets suelen ser horizontales: cada frame uno al lado del otro de izquierda a derecha.');
        } else if (w % h !== 0) {
            showAdvice(`Tu imagen no se divide en frames cuadrados exactos. El ancho (${w}px) no es múltiplo de la altura (${h}px). Se usarán ${numFrames} frame(s) y se ignorarán los píxeles sobrantes.`);
        }

        if (numFrames === 1) {
            showAdvice('Solo se ha detectado 1 frame. Para ver una animación, tu spritesheet debe tener varios frames en horizontal (ej: 4 frames de 64×64 = imagen de 256×64).');
        }
    }

    // --- Show Preview ---
    function showPreview() {
        uploadSection.classList.add('hidden');
        previewSection.classList.remove('hidden');

        // Draw full spritesheet
        drawSpritesheet();
    }

    function drawSpritesheet() {
        const ctx = spritesheetCanvas.getContext('2d');
        // Scale spritesheet to fit nicely (max 2x for small sprites)
        const displayScale = Math.max(1, Math.min(3, Math.floor(450 / spriteImage.width)));
        spritesheetCanvas.width = spriteImage.width * displayScale;
        spritesheetCanvas.height = spriteImage.height * displayScale;
        ctx.imageSmoothingEnabled = false;
        ctx.drawImage(spriteImage, 0, 0, spritesheetCanvas.width, spritesheetCanvas.height);

        // Setup frame highlight
        const highlightW = frameSize * displayScale;
        const highlightH = spriteImage.height * displayScale;
        frameHighlight.style.width = highlightW + 'px';
        frameHighlight.style.height = highlightH + 'px';
        frameHighlight.style.top = spritesheetCanvas.offsetTop + 'px';
        frameHighlight.style.display = 'block';
        frameHighlight.dataset.scale = displayScale;
        frameHighlight.dataset.frameWidth = highlightW;
    }

    function updateHighlight() {
        const displayScale = parseFloat(frameHighlight.dataset.scale) || 1;
        const fw = parseFloat(frameHighlight.dataset.frameWidth) || frameSize;
        frameHighlight.style.left = (spritesheetCanvas.offsetLeft + currentFrame * fw) + 'px';
        frameHighlight.style.top = spritesheetCanvas.offsetTop + 'px';
    }

    // --- Animation Loop ---
    function startAnimation() {
        if (animationId) cancelAnimationFrame(animationId);
        currentFrame = 0;
        lastFrameTime = 0;
        animationLoop(0);
    }

    function animationLoop(timestamp) {
        animationId = requestAnimationFrame(animationLoop);

        const interval = 1000 / fps;
        if (timestamp - lastFrameTime < interval) return;
        lastFrameTime = timestamp;

        // Draw current frame on animation canvas
        const ctx = animationCanvas.getContext('2d');
        const drawSize = frameSize * scale;
        animationCanvas.width = drawSize;
        animationCanvas.height = drawSize;
        ctx.imageSmoothingEnabled = false;
        ctx.clearRect(0, 0, drawSize, drawSize);
        ctx.drawImage(
            spriteImage,
            currentFrame * frameSize, 0, frameSize, frameSize, // source
            0, 0, drawSize, drawSize                           // destination
        );

        // Update info
        infoCurrentFrame.textContent = `${currentFrame + 1} / ${numFrames}`;

        // Update highlight on spritesheet
        updateHighlight();

        // Advance frame
        currentFrame = (currentFrame + 1) % numFrames;
    }

    // --- Controls ---
    fpsSlider.addEventListener('input', (e) => {
        fps = parseInt(e.target.value);
        fpsValue.textContent = fps;
    });

    scaleSlider.addEventListener('input', (e) => {
        scale = parseInt(e.target.value);
        scaleValue.textContent = scale;
    });

    // --- Reload ---
    btnReload.addEventListener('click', () => {
        if (animationId) cancelAnimationFrame(animationId);
        spriteImage = null;
        frameSize = 0;
        numFrames = 0;
        currentFrame = 0;
        frameHighlight.style.display = 'none';
        fileInput.value = '';
        previewSection.classList.add('hidden');
        uploadSection.classList.remove('hidden');
        hideAdvice();
    });

    // --- Advice helpers ---
    function showAdvice(msg) {
        adviceText.textContent = msg;
        adviceBar.classList.remove('hidden');
    }

    function hideAdvice() {
        adviceBar.classList.add('hidden');
    }

})();
