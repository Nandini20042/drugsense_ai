import fs from 'fs';
import path from 'path';

export class Logger {
  private readonly logFilePath: string;

  constructor(logDir: string, runId: string) {
    fs.mkdirSync(logDir, { recursive: true });
    this.logFilePath = path.join(logDir, `execution-${runId}.log`);
  }

  private write(level: string, message: string): void {
    const line = `[${new Date().toISOString()}] [${level}] ${message}\n`;
    fs.appendFileSync(this.logFilePath, line);
    if (level === 'ERROR') {
      console.error(line.trimEnd());
    } else {
      console.log(line.trimEnd());
    }
  }

  info(message: string): void {
    this.write('INFO', message);
  }

  warn(message: string): void {
    this.write('WARN', message);
  }

  error(message: string): void {
    this.write('ERROR', message);
  }

  getPath(): string {
    return this.logFilePath;
  }
}
