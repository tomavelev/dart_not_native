// A job with continue-on-error can look successful after a failed step.
// Require positive evidence of the build, or of GitHub failing to assign it.
import { execFileSync } from 'node:child_process';
import { appendFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export function verdict(job, annotations) {
  if (job.status !== 'completed' || !Array.isArray(job.steps)) return 'failed';
  if (job.conclusion === 'success' &&
      job.steps.some(s => s.name === 'Build simulator app' && s.conclusion === 'success') &&
      job.steps.every(s => ['success', 'skipped'].includes(s.conclusion))) {
    return 'built';
  }
  if (job.steps.length || job.runner_id !== 0 || job.runner_name !== '' ||
      !['cancelled', 'failure', 'success'].includes(job.conclusion)) return 'failed';

  const errors = annotations.filter(a => a.annotation_level === 'failure');
  const shortage = errors.length === 1 &&
    errors[0].message === 'The job was not acquired by Runner of type hosted even after multiple attempts' &&
    annotations.some(a => a.annotation_level === 'notice' &&
      a.message.startsWith('Due to capacity constraints, jobs targeting macOS '));
  return shortage ? 'unverified' : 'failed';
}

function api(path) {
  return JSON.parse(execFileSync('gh', ['api', 'repos/' + process.env.GITHUB_REPOSITORY + '/' + path],
    { encoding: 'utf8' }));
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { jobs } = api('actions/runs/' + process.env.GITHUB_RUN_ID + '/jobs?filter=latest');
  const ios = jobs.filter(j => j.name === 'iOS native compile');
  if (ios.length !== 1) throw new Error('Expected exactly one iOS compile job');
  const job = ios[0];
  const annotations = job.steps?.length === 0
    ? api('check-runs/' + job.id + '/annotations') : [];
  const result = verdict(job, annotations);
  const message = {
    built: 'iOS simulator build passed.',
    unverified: 'iOS unverified. GitHub could not assign a macOS runner. Re-run all jobs to verify iOS.',
    failed: 'iOS build did not pass. Check the compile job and re-run all jobs after resolving the failure.',
  }[result];
  appendFileSync(process.env.GITHUB_STEP_SUMMARY, message + '\n');
  if (result === 'unverified') console.log('::warning::' + message);
  if (result === 'failed') throw new Error(message);
}
