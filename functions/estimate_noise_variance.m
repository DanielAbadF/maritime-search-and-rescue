
function [var_n, sigma] = estimate_noise_variance(I)

    % Convert image to double
    I = im2double(I);

    % Second-difference filter
    h = [1 -2 1] / sqrt(6);

    % Number of color channels
    channels = size(I, 3);

    residuals = [];

    % Apply the filter to each channel
    for c = 1:channels

        D = conv2(I(:,:,c), h, 'valid');

        residuals = [residuals; D(:)];

    end

    % Median absolute deviation
    m = median(residuals);
    MAD = median(abs(residuals - m));

    % Estimate Gaussian noise standard deviation
    sigma = MAD / 0.6745;

    % Noise variance
    var_n = sigma^2;

end
