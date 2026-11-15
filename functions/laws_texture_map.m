
function [classMap, models] = laws_texture_map(I, textures)

    % Convert input image to grayscale
    I = im2double(I);

    if size(I, 3) == 3
        I = rgb2gray(I);
    end

    [rows, cols] = size(I);

    % Laws 1D vectors
    L = [1; 2; 1] / 6;
    E = [1; 0; -1] / 2;
    S = [1; -2; 1] / 2;

    vectors = {L, E, S};

    % Construct the 9 Laws filters
    kernels = cell(1, 9);

    k = 1;
    for i = 1:3
        for j = 1:3
            kernels{k} = vectors{i} * vectors{j}';
            k = k + 1;
        end
    end

    % Train one 9D model for each texture
    models = zeros(3, 9);

    for j = 1:3

        T = im2double(textures{j});

        if size(T, 3) == 3
            T = rgb2gray(T);
        end

        for k = 1:9

            response = imfilter(T, kernels{k}, ...
                                'conv', 'replicate');

            models(j, k) = mean(response(:).^2);

        end
    end

    % Calculate the distance to each texture model
    distances = zeros(rows, cols, 3);

    localWindow = ones(3, 3) / 9;

    for k = 1:9

        response = imfilter(I, kernels{k}, ...
                            'conv', 'replicate');

        % Local texture energy
        energy = imfilter(response.^2, localWindow, ...
                          'conv', 'replicate');

        for j = 1:3
            distances(:,:,j) = distances(:,:,j) ...
                + abs(energy - models(j, k));
        end
    end

    % Assign each pixel to its closest texture model
    [~, classMap] = min(distances, [], 3);

end
