import assert from 'node:assert/strict';
import test from 'node:test';
import { verdict } from './ios-result.mjs';

const queued = {
  status: 'completed', conclusion: 'cancelled', runner_id: 0, runner_name: '', steps: [],
};
const capacity = {
  annotation_level: 'notice',
  message: 'Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times.',
};
const unavailable = {
  annotation_level: 'failure',
  message: 'The job was not acquired by Runner of type hosted even after multiple attempts',
};
const cancelled = { annotation_level: 'failure', message: 'The run was canceled by a user.' };
const build = { name: 'Build simulator app', conclusion: 'success' };
const passed = { ...queued, runner_id: 123, runner_name: 'mac', conclusion: 'success', steps: [build] };

test('successful simulator compile', () => {
  assert.equal(verdict(passed, []), 'built');
});

test('confirmed macOS shortage without any runner or steps', () => {
  assert.equal(verdict(queued, [unavailable, capacity]), 'unverified');
});

test('no exception for cancellation, partial evidence or an assigned runner', () => {
  for (const annotations of [[], [capacity], [unavailable], [cancelled, capacity],
      [unavailable, capacity, cancelled]]) {
    assert.equal(verdict(queued, annotations), 'failed');
  }
  for (const change of [{runner_id: 123}, {steps: [build]}, {status: 'queued'}, {steps: null}]) {
    assert.equal(verdict({...queued, ...change}, [unavailable, capacity]), 'failed');
  }
});

test('setup, compile, skipped compile and cleanup failures block even with continue-on-error', () => {
  for (const steps of [[], [{name: 'Checkout', conclusion: 'failure'}],
      [{...build, conclusion: 'failure'}], [{...build, conclusion: 'skipped'}],
      [build, {name: 'Post checkout', conclusion: 'failure'}]]) {
    assert.equal(verdict({...passed, steps}, [unavailable, capacity]), 'failed');
  }
});
