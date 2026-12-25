import fs from 'node:fs';
const f = 'Jenkinsfile';
let t = fs.readFileSync(f, 'utf8');
const start = t.indexOf("        stage('Quality gate') {");
const end = t.indexOf("        stage('Delivery') {");
const gate = `        stage('Quality gate') {
            steps {
                dir('scripts') {
                    sh './quality-gate.sh'
                }
            }
        }

`;
t = t.slice(0, start) + gate + t.slice(end);
fs.writeFileSync(f, t, { encoding: 'utf8' });
console.log('ok');
