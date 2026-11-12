
function [L, distances, profile] = estimate_blur_length(I, angle)

    % Convert to grayscale
    if size(I, 3) == 3
        I = rgb2gray(I);
    end

    I = im2double(I);

    [rows, cols] = size(I);

    % Apply a 2D Hann window
    wr = 0.5 - 0.5*cos(2*pi*(0:rows-1)'/(rows-1));
    wc = 0.5 - 0.5*cos(2*pi*(0:cols-1)/(cols-1));

    I = I .* (wr * wc);

    % Compute the cepstrum
    F = fft2(I);
    C = real(ifft2(log(abs(F) + eps)));
    C = fftshift(C);

    % Center of the cepstrum
    cy = floor(rows/2) + 1;
    cx = floor(cols/2) + 1;

    % Distances along the blur direction
    distances = 1:35;

    dx = distances * cosd(angle);
    dy = -distances * sind(angle);

    % Sample both directions
    p1 = interp2(C, cx + dx, cy + dy, 'linear');
    p2 = interp2(C, cx - dx, cy - dy, 'linear');

    rawProfile = (p1 + p2) / 2;

    % Remove the slowly varying trend
    trend = movmedian(rawProfile, 9);
    profile = rawProfile - trend;

    % Search only within the permitted blur lengths
    valid = distances >= 5 & distances <= 30;

    candidateDistances = distances(valid);
    candidateValues = profile(valid);

    [~, idx] = min(candidateValues);

    L = candidateDistances(idx);

end
