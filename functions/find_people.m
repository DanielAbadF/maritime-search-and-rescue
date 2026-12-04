
function [people, L] = find_people(I, flight, textures)

    %% Step 1: Estimate motion blur length

    angle = flight.blur_angle_deg;

    [L, distances, profile] = ...
        estimate_blur_length(I, angle);

    %% Step 2: Estimate noise variance

    [var_n, ~] = estimate_noise_variance(I);

    %% Step 3: Wiener restoration

    % Generate the motion blur PSF
    h = fspecial('motion', L, angle);

    % Apply border treatment
    I_tapered = blur_edge(I, h);

    % Restore the image
    J = restore_image(I_tapered, L, angle, var_n);

    %% Step 4: Laws texture classification

    [classMap, ~] = laws_texture_map(J, textures);

    % Remove isolated classification errors
    classMap_clean = majority_voting(classMap, 3);

    %% Step 5: K-means color segmentation

    k = 6;

    [vestMask, clusterMap, M, ~] = ...
        segment_vests(J, k);

    %% Step 6: Filter people candidates

    [accepted, rejected, ~, ~] = ...
        filter_people_candidates( ...
            J, vestMask, classMap_clean, flight);

    %% Step 7: Convert pixel positions to world coordinates

    people = pixels_to_world(accepted, flight, size(I));

    %% Print results

    fprintf('\nImage: %s\n', string(flight.file));
    fprintf('Estimated blur length: %d pixels\n', L);
    fprintf('People detected: %d\n', size(people, 1));

    for i = 1:size(people, 1)

        fprintf('Person %d: North = %.2f m, East = %.2f m\n', ...
            i, people(i,1), people(i,2));

    end

    %% Step 8: Create the six required subplots

    figure( ...
        'Name', sprintf('Processing - %s', string(flight.file)), ...
        'NumberTitle', 'off', ...
        'Color', 'w', ...
        'Position', [80, 80, 1400, 800]);

    %% Subplot 1: Degraded image

    subplot(2, 3, 1);

    imshow(I);
    title('Degraded');

    %% Subplot 2: Blur length estimation

    subplot(2, 3, 2);

    plot(distances, profile, 'b', 'LineWidth', 1.5);
    hold on;

    [~, idx] = min(abs(distances - L));

    plot(L, profile(idx), 'ro', ...
        'MarkerSize', 8, ...
        'LineWidth', 2);

    xlabel('Distance [pixels]');
    ylabel('Detrended cepstrum');

    title(sprintf('Blur: L = %d px', L));

    grid on;
    hold off;

    %% Subplot 3: Wiener restoration

    subplot(2, 3, 3);

    imshow(J);
    title('Wiener restoration');

    %% Subplot 4: Laws texture classification

    ax4 = subplot(2, 3, 4);

    imagesc(classMap_clean);
    axis image;

    % Texture colors
    cmap = [
        0.1 0.4 0.9;   % Water
        0.9 0.9 0.9;   % Foam
        0.6 0.3 0.1    % Boat
    ];

    colormap(ax4, cmap);
    clim([0.5 3.5]);

    cb = colorbar;
    cb.Ticks = [1 2 3];
    cb.TickLabels = {'Water', 'Foam', 'Boat'};

    title('Laws textures');

    %% Subplot 5: K-means color clusters

    ax5 = subplot(2, 3, 5);

    % Number of clusters actually returned
    nClusters = size(M, 1);

    % Dark blue for pixels excluded from clustering
    backgroundColor = [0.08, 0.22, 0.35];

    % Give each cluster a different color
    clusterColors = lines(nClusters);

    % Label 0 represents pixels outside k-means
    clusterCmap = [backgroundColor; clusterColors];

    % Display cluster assignments
    imagesc(clusterMap);
    axis image;

    colormap(ax5, clusterCmap);
    clim([-0.5, nClusters + 0.5]);

    hold on;

    % Highlight orange candidates with an orange outline
    if any(vestMask(:))

        contour(double(vestMask), [0.5 0.5], ...
            'LineColor', [1 0.45 0], ...
            'LineWidth', 1.5);

    end

    hold off;

    % Colorbar with cluster identifiers
    cb = colorbar;
    cb.Ticks = 0:nClusters;

    clusterLabels = cell(1, nClusters + 1);
    clusterLabels{1} = 'Other';

    for j = 1:nClusters

        clusterLabels{j+1} = sprintf('C%d', j);

    end

    cb.TickLabels = clusterLabels;

    title('K-means');

    %% Subplot 6: Final people detection

    subplot(2, 3, 6);

    imshow(J);
    hold on;

    % Rejected candidates: yellow crosses
    if ~isempty(rejected)

        plot(rejected(:,1), rejected(:,2), 'yx', ...
            'MarkerSize', 10, ...
            'LineWidth', 2);

    end

    % Accepted people: green circles
    if ~isempty(accepted)

        plot(accepted(:,1), accepted(:,2), 'go', ...
            'MarkerSize', 10, ...
            'LineWidth', 2);

    end

    % Display world coordinates
    [rows, cols, ~] = size(J);

    for i = 1:size(people, 1)

        label = sprintf('N: %.1f, E: %.1f', ...
            people(i,1), people(i,2));

        % Choose label position according to the
        % candidate's location in the image
        x = accepted(i,1);
        y = accepted(i,2);

        if x > cols / 2
            textX = x - 140;
        else
            textX = x + 12;
        end

        if y > rows - 25
            textY = y - 12;
        else
            textY = y + 12;
        end

        % Keep the label inside the image
        textX = max(5, min(textX, cols - 140));
        textY = max(15, min(textY, rows - 5));

        text(textX, textY, label, ...
            'Color', 'g', ...
            'FontSize', 9, ...
            'FontWeight', 'bold', ...
            'BackgroundColor', 'k', ...
            'Margin', 2);

    end

    title(sprintf('People: %d', size(people, 1)));

    hold off;

    %% Overall figure title

    sgtitle(sprintf('Man Overboard - %s', ...
        string(flight.file)), ...
        'FontSize', 16, ...
        'FontWeight', 'bold');

end

