
function [vestMask, clusterMap, M, orangeClusters] = segment_vests(I, k)

    if nargin < 2
        k = 6;
    end

    % Convert image to HSV
    I = im2double(I);
    HSV = rgb2hsv(I);

    H = HSV(:,:,1);
    S = HSV(:,:,2);
    V = HSV(:,:,3);

    [rows, cols, ~] = size(I);

    % Select potentially warm-colored pixels
    % This prevents the abundant water pixels from
    % dominating the clustering.
    warmMask = H >= 0.02 & H <= 0.17 & ...
               S >= 0.30 & V >= 0.18;

    % Initialize outputs
    vestMask = false(rows, cols);
    clusterMap = zeros(rows, cols);
    M = zeros(0, 3);
    orangeClusters = [];

    if ~any(warmMask(:))
        return;
    end

    % Circular representation of hue
    X = [
        S(warmMask) .* cos(2*pi*H(warmMask)), ...
        S(warmMask) .* sin(2*pi*H(warmMask)), ...
        V(warmMask)
    ];

    % Ensure that k does not exceed the number
    % of distinct points
    k = min(k, size(unique(X, 'rows'), 1));

    % Cluster using our own Lab 08 implementation
    [LUT, M, ~] = kmeans(X, k);

    % Put cluster labels back into the image
    clusterMap(warmMask) = LUT(:);

    % Recover hue and saturation of centroids
    centerH = mod(atan2(M(:,2), M(:,1)) / (2*pi), 1);
    centerS = sqrt(M(:,1).^2 + M(:,2).^2);
    centerV = M(:,3);

    % Select clusters whose centers are orange
    % Select bright, saturated orange clusters
    orangeClusters = find( ...
    centerH >= 0.025 & centerH <= 0.17 & ...
    centerS >= 0.30 & centerV >= 0.30);

% Keep both bright and darker orange candidates
    vestMask = ismember(clusterMap, orangeClusters) & ...
            warmMask & ...
            H >= 0.025 & H <= 0.17 & ...
            S >= 0.30 & V >= 0.30;

end
