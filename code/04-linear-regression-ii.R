library(sandwich)
library(calibrate)
library(MASS)
library(glmnet)

set.seed(123)

# Size of classical and robust tests

rejection_frequency <- function(gamma, se='standard', n=50, n_rep=1, alpha=0.05, beta1=0, x_params=c(0,10)){
  x_min <- x_params[1]
  x_max <- x_params[2]
  is_rejected <- replicate(n_rep, {
    x <- runif(n = n, min = x_min, max = x_max)
    eps_sd <- diag(0.3*x^gamma)
    eps<-eps_sd %*% rnorm(n = n, mean = 0, sd = 1)
    y<-1+ beta1*x + eps
    m<-lm(y ~ x)
    if (se=='standard'){
      t = (coef(m)["x"] - 0)/sqrt(vcov(m)["x", "x"])
    } else {
      t = (coef(m)["x"] - 0)/sqrt(vcovHC(m, type=se)["x", "x"])
    }
    pval <-2*pt(-abs(t), df = m$df.residual)
    pval < alpha
  }) 
  mean(is_rejected)
}

n_rep <- 1000
gamma_list <- c(0, 0.5, 1, 1.5)
n_list <- c(30, 100, 500)
rejection_mat_standard <- sapply(n_list, function(n){sapply(gamma_list, rejection_frequency, se='standard', n=n, n_rep=n_rep)})
colnames(rejection_mat_standard) <- paste0("n = ", n_list)
rownames(rejection_mat_standard) <- gamma_list
rejection_mat_standard

rejection_mat_HC3 <- sapply(n_list, function(n){sapply(gamma_list, rejection_frequency, se='HC3', n=n, n_rep=n_rep)})
colnames(rejection_mat_HC3) <- paste0("n = ", n_list)
rownames(rejection_mat_HC3) <- gamma_list
rejection_mat_HC3

# Ridge versus OLS under multicollinearity

mse <- function(r, type='OLS', n=50, n_rep=1){
  mu <- c(0,0)
  Sigma <- r * ones(2) + (1-r) * diag(2)
  beta <- c(1,1)
  errors <- replicate(n_rep, {
    X <- MASS::mvrnorm(n = n, mu = mu, Sigma=Sigma)
    eps <- rnorm(n = n, mean = 0, sd = 4)
    y <- X %*% beta + eps
    if (type=='OLS'){
      m<-lm(y ~ X)
      sum((m$coefficients[2:3]-beta)^2) 
    } else if (type=='ridge'){
      cv <- cv.glmnet(X,y,alpha=0,nfolds=10)
      beta_hat <- as.numeric(coef(cv, s = "lambda.min"))[-1]
      sum((beta_hat-beta)^2) 
    }
  })
  mean(errors)
}

n <- 50
n_rep <- 500
r_list <- c(0, 0.5, 0.9, 0.99)

mse_OLS <- sapply(r_list, mse, type='OLS', n=n, n_rep=n_rep)
names(mse_OLS) <- paste0("r = ", r_list)
mse_OLS

mse_ridge <- sapply(r_list, mse, type='ridge', n=n, n_rep=n_rep)
names(mse_ridge) <- paste0("r = ", r_list)
mse_ridge

