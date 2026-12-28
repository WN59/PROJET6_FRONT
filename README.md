# Olympic Participation Tracker

## Context

The **Olympic Participation Tracker** is an application designed to record and analyze countries' participation in the Olympic Games. It provides statistics on medals obtained by each country, helping users gain insights into historical performance. Although the application is currently in its early development stages, we aim to create a robust and user-friendly tool for Olympic enthusiasts.

## Technical Context

The application is built using **Angular 14.1** and relies on **npm** for package management. Angular offers a powerful framework for creating dynamic web applications, and npm simplifies the process of managing dependencies and scripts.

Summary:

- **NodeJS**: Tested with version 20.11.0
- **NPM**: Tested with version 10.2.4
- **NGINX**: Tested with version 1.27

### Local prerequisites

- Node.js 20.19+, 22.12+ or 24+ (required by Angular 20; also verified with Node 24.21 and npm 11.6).
- Google Chrome, used by Karma to run the unit tests in headless mode.
- Port `4200` must be free for the dev server.

## Getting Started

### Install dependencies

Run `npm i` in local development to install NodeJS dependencies. If you are installing the app on a CI environment prefer to use `npm ci`. you can also change npm cache directory to your working directory as following

```bash
npm ci --cache .npm --prefer-offline
```

## Development server

Run `ng serve` for a dev server. Navigate to `http://localhost:4200/`. The application will automatically reload if you change any of the source files.

### Build

Run `npm run build` to build the project. The build artifacts will be stored in the `dist/` directory.

### Test

To run tests and ensure the application's functionality, use the following command:

```bash
npm test
```

Our test suite covers critical components, ensuring stability and reliability.

#### Unified test script

`run-tests.sh` is the same file in the back-end and front-end repositories. It detects the project type (Gradle or npm), checks the required tools, runs the unit tests and collects the JUnit XML reports in `test-results/`. The CI workflow uses it too.

```bash
./run-tests.sh
```

On Windows, run it from Git Bash. Google Chrome is required, and the dependencies are installed with `npm ci` if `node_modules` is missing.

| Exit code | Meaning |
|-----------|---------|
| `0` | All tests passed |
| `1` | At least one test failed |
| `2` | The tests could not run (missing tool, wrong JDK, compilation error...) |

### Continuous integration

The GitHub Actions workflow `.github/workflows/ci.yml` runs on every pull request and on every push to `main`. It is the same file in the back-end and front-end repositories. In this one, it:

1. sets up Node.js 24 and the npm cache;
2. runs `./run-tests.sh`;
3. publishes the JUnit report, visible in the "Test report" check and in the run summary.

The `Tests` job must pass before a pull request can be merged into `main`.

#### Docker image

When the tests pass, the `Docker image` job builds the `Dockerfile` and pushes the image to the GitHub Container Registry. The tag is the branch name followed by the short commit SHA (a `/` in the branch name becomes `-`), for example `ghcr.io/wn59/projet6_front:main-a1b2c3d`. Pull requests from forks only build the image.

```bash
docker pull ghcr.io/wn59/projet6_front:<tag>
docker run --rm -p 8081:80 ghcr.io/wn59/projet6_front:<tag>
```

The application is then available on http://localhost:8081.

#### Releases

On every push to `main`, once the image is published, the `Release` job runs [semantic-release](https://semantic-release.gitbook.io/). It reads the [Conventional Commits](https://www.conventionalcommits.org/) since the last version and decides the next one:

| Commit on `main` | Release |
|---|---|
| `fix: ...` | patch (`1.0.1`) |
| `feat: ...` | minor (`1.1.0`) |
| `feat!: ...` or `BREAKING CHANGE:` in the footer | major (`2.0.0`) |
| `docs:`, `test:`, `ci:`, `chore:`... | none |

Pull requests are squashed, so the pull request title is the commit message that counts.

For each release, `set-version.sh` writes the version in `package.json` and `package-lock.json`, the image `ghcr.io/wn59/projet6_front:<version>` is pushed, then the `v<version>` tag and the GitHub release with its changelog are created. The updated file is not committed: `main` is protected, and the Git tag is the source of truth. The settings are in `.releaserc.yml`.

### Packaging

To package the application for distribution, run:

```bash
npm pack
```

This will create a distributable package containing the compiled code and necessary assets.

### Deploy on nginx

To deploy application on nginx web server with docker you can use nginx config located in the `nginx` folder. This one configure the root application folder in the `/app` folder.

After building the app copy the `dist/olympic-games-starter/browser` folder (output of Angular's application builder) to the root application folder in the docker image.

### Run with Docker

The `Dockerfile` uses a multi-stage build: a Node 24 stage installs the dependencies with `npm ci` and builds the app, then an Nginx 1.30 stage serves the static files with `nginx/nginx.conf`. The final image contains neither Node nor the sources, and Nginx runs as the non-root `nginx` user.

```bash
docker compose up -d --build
```

The application is then available on http://localhost. Check the container health with `docker compose ps` and stop it with `docker compose down`.

### Publishing to GitLab Registry

To publish the application to a GitLab registry, follow these steps:

1. **Change Application Scope**:
   - Change the application scope for your new gitlab group. For example, if your repository url is `https://gitlab.com/your-gitlab-group-slug/olympic-games-starter` change the application name to `@your-gitlab-group-slug/olympic-games-starter`
   ```json
   {
      "name": "@your-gitlab-group-slug/olympic-games-starter",
      ...
   }
   ```
2. To publish, you need to create a file named `.npmrc` with the following content :

   ```ini
   @your-gitlab-group-slug:registry=https://gitlab.com/api/v4/projects/${GITLAB_PROJECT_ID}/packages/npm/
   //gitlab.com/api/v4/projects/${GITLAB_PROJECT_ID}/packages/npm/:_authToken="${GITLAB_TOKEN}"
   ```

3. **Set Environment Variables**:
   - Ensure that the following environment variables are specified:
     - `GITLAB_PROJECT_ID`: The ID of your GitLab project.
     - `GITLAB_TOKEN`: Your GitLab deploy token.
4. **Execute the Publish Command**:
   ```bash
   npm publish
   ```
   This will publish the package to your GitLab registry.
