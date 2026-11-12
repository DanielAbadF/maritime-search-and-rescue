
function Y = blur_edge(I, h)

    I = im2double(I);

    [rows, cols, channels] = size(I);

    % Width of the border transition
    b = min(12, ceil(max(size(h)) / 2));
    b = min(b, floor(min(rows, cols) / 2));

    % Smooth transition from 0 at the border to 1 inside
    t = (0:b-1)' / b;
    ramp = 0.5 - 0.5*cos(pi*t);

    % Row weights
    wr = ones(rows, 1);
    wr(1:b) = ramp;
    wr(end-b+1:end) = flipud(ramp);

    % Column weights
    wc = ones(1, cols);
    wc(1:b) = ramp';
    wc(end-b+1:end) = fliplr(ramp');

    % Two-dimensional weight mask
    W = wr * wc;

    Y = zeros(size(I));

    for c = 1:channels

        channel = I(:,:,c);

        % Blur the image using circular boundary conditions
        B = imfilter(channel, h, 'conv', 'circular');

        % Blend near the borders
        Y(:,:,c) = W .* channel + (1-W) .* B;

    end

end
