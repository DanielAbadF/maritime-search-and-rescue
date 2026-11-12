
function J = restore_image(I, L, angle, var_n)

    I = im2double(I);

    [rows, cols, channels] = size(I);

    % Create the motion blur PSF
    h = fspecial('motion', L, angle);

    % Convert the PSF to the frequency domain
    H = psf2otf(h, [rows, cols]);

    J = zeros(size(I));

    for c = 1:channels

        % Select the current color channel
        y = I(:,:,c);

        % Fourier transform of the degraded channel
        Y = fft2(y);

        % Approximate noise-to-signal power ratio
        K = var_n / max(var(y(:)), eps);

        % Wiener filter
        W = conj(H) ./ (abs(H).^2 + K);

        % Restore the channel
        J(:,:,c) = real(ifft2(W .* Y));

    end

    % Restrict values to the valid intensity range
    J = min(max(J, 0), 1);

end
