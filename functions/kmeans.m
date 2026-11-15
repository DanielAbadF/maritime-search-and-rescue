
function [LUT, M, iter] = kmeans(S, k)

    S = double(S);

    [n, d] = size(S);

    if n == 0 || k < 1 || k > n || k ~= floor(k)
        error('Invalid number of clusters or empty dataset.');
    end

    maxIter = 100;

    M = zeros(k, d);

    % Choose the first centroid far from the data mean
    center = mean(S, 1);

    distances = sum((S - center).^2, 2);

    [~, idx] = max(distances);
    M(1, :) = S(idx, :);

    % Distance to the nearest selected centroid
    minDist = sum((S - M(1,:)).^2, 2);

    % Select the remaining centroids far apart
    for j = 2:k

        [~, idx] = max(minDist);

        M(j, :) = S(idx, :);

        newDist = sum((S - M(j,:)).^2, 2);

        minDist = min(minDist, newDist);

    end

    LUT = zeros(n, 1);

    for iter = 1:maxIter

        % Calculate squared distances to each centroid
        D = zeros(n, k);

        for j = 1:k
            D(:,j) = sum((S - M(j,:)).^2, 2);
        end

        % Assign each point to its nearest centroid
        [minDistances, newLUT] = min(D, [], 2);

        % Stop when assignments no longer change
        if isequal(newLUT, LUT)
            break;
        end

        LUT = newLUT;

        % Update centroids
        for j = 1:k

            points = S(LUT == j, :);

            if ~isempty(points)

                M(j, :) = mean(points, 1);

            else

                % Reinitialize an empty cluster
                [~, idx] = max(minDistances);
                M(j, :) = S(idx, :);

            end

        end

    end

    % Ensure labels correspond to the final centroids
    D = zeros(n, k);

    for j = 1:k
        D(:,j) = sum((S - M(j,:)).^2, 2);
    end

    [~, LUT] = min(D, [], 2);

end
