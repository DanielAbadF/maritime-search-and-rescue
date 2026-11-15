
function O = majority_voting(I, w_dia)

    % Check window size
    if w_dia < 1 || mod(w_dia, 2) == 0
        error('Window size must be a positive odd integer.');
    end

    % Get the different classes
    classes = unique(I(:));

    % Create the neighborhood window
    window = ones(w_dia, w_dia);

    % Count votes for each class
    votes = zeros([size(I), numel(classes)]);

    for k = 1:numel(classes)
        mask = double(I == classes(k));

        votes(:,:,k) = imfilter(mask, window, ...
                               'conv', 'replicate');
    end

    % Find the class with the highest number of votes
    [maxVotes, idx] = max(votes, [], 3);

    O = reshape(classes(idx), size(I));

    % Preserve original class in case of a tie
    for k = 1:numel(classes)
        keep = (I == classes(k)) & ...
               (votes(:,:,k) == maxVotes);

        O(keep) = classes(k);
    end

end
