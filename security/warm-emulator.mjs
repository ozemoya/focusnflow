import assert from 'node:assert/strict';
assert.equal(process.env.GCLOUD_PROJECT,'demo-focusnflow');
const response=await fetch('http://127.0.0.1:5001/demo-focusnflow/us-east1/studyCommand',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({data:{}}),signal:AbortSignal.timeout(60000)});
const result=await response.json();assert.equal(result.error?.status,'UNAUTHENTICATED');console.log('Local function worker warmed; anonymous denial verified.');
