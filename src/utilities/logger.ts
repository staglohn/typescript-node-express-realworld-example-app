import { createLogger, format, transports } from 'winston';
import { ENVIRONMENT } from "./secrets";

const logLevel = ENVIRONMENT === 'dev' ? 'debug' : 'warn';

export default createLogger({
  level            : logLevel,
  format           : format.combine(
    format.timestamp(),
    format.errors({stack: true}),
    format.json()
  ),
  transports       : [
    new transports.Console({
      format: format.combine(
        format.colorize(),
        format.simple()
      ),
    }),
  ],
  exceptionHandlers: [
    new transports.Console({
      format: format.combine(
        format.timestamp(),
        format.errors({stack: true}),
        format.json()
      ),
    })
  ],
  exitOnError      : false, // do not exit on handled exceptions
});
