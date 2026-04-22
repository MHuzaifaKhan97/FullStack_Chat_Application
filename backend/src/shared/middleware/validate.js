const { validationResult } = require('express-validator');
const { ValidationError } = require('../utils/errors');

/**
 * Run after express-validator chains.
 * Collects all validation errors and throws a ValidationError.
 */
const validate = (req, res, next) => {
  const result = validationResult(req);
  if (!result.isEmpty()) {
    const errors = result.array().map((e) => ({
      field: e.path || e.param,
      message: e.msg,
    }));
    return next(new ValidationError('Validation failed', errors));
  }
  next();
};

module.exports = { validate };
