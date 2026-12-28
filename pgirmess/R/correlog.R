"correlog" <-
function(coords,z,method="Moran",nbclass=NULL,...){
    meth_idx <- pmatch(method, c("Moran", "Geary"), nomatch = 3)
    if (meth_idx == 3) stop("Method must be 'Moran' or 'Geary'")

    dnearneigh_quiet <- function(...) {
        withCallingHandlers(
            dnearneigh(...),
            warning = function(w) {
                if (grepl("neighbour object has ", conditionMessage(w), fixed = TRUE)) {
                    invokeRestart("muffleWarning")
                }
            }
        )
    }

    coords<-as.matrix(coords)
    matdist<-dist(coords)
    if (is.null(nbclass)) nbclass<-nclass.Sturges(matdist)
    etendue<-range(matdist)
    breaks1<-seq(etendue[1],etendue[2],l=nbclass+1)
    breaks2<-breaks1+0.000001
    breaks<-cbind(breaks1[1:length(breaks1)-1],breaks2[2:length(breaks2)])
    breaks[1,1] <- breaks[1,1] - 1e-6 # to avoid exclusion of points on the limit (Colin Beale)
    
    lst.nb1<-rep(list(NA),nbclass)
    lst.z1<-rep(list(NA),nbclass)
    for(i in 1:length(breaks[,1])){
        nb<-dnearneigh_quiet(coords, breaks[i,1],breaks[i,2])
        zero<-which(card(nb)==0)
        if (nrow(coords) - length(zero) < 2L) {
            lst.z1[[i]]<-numeric(0)
        } else if (length(zero)>0){ 
            lst.nb1[[i]]<-dnearneigh_quiet(coords[-zero, , drop = FALSE], breaks[i,1],breaks[i,2])
            lst.z1[[i]]<-z[-zero]
        } else {
            lst.nb1[[i]]<-nb
            lst.z1[[i]]<-z
        }
     }
     
     lst.res1<-rep(list(NA),nbclass)
     meth<-NULL
     for(i in 1:length(breaks[,1])){
        if (!inherits(lst.nb1[[i]], "nb")) {
            lst.res1[[i]]<-c(x=NA_real_,p=NA_real_,N=0)
            next
        }
        N<-sum(card(lst.nb1[[i]]))
        xt <- switch(meth_idx,
            try(moran.test(lst.z1[[i]], nb2listw(lst.nb1[[i]],style = "W"), ...), silent = TRUE),
            try(geary.test(lst.z1[[i]],nb2listw(lst.nb1[[i]], style = "W"), ...), silent = TRUE))
        if(inherits(xt,"try-error")) {
            x<-NA_real_
            p<-NA_real_
        } else {
            if (is.null(meth)) meth<-names(xt[[3]][1])
            x<-xt$estimate[1]
            p<-xt$p.value
        }
        lst.res1[[i]]<-c(x=x,p=p,N=N)
      }
      
      mat<-matrix(unlist(lst.res1),ncol=3,byrow=TRUE)
      if (all(is.na(mat[,1]))) stop("Bad selection of class breaks, try another one...")
      res<-cbind(dist.class=rowMeans(breaks),coef=mat[,1],p.value=mat[,2],n=mat[,3])
      attributes(res)<-c(attributes(res),list(Method=meth))
      class(res)<-c("correlog","matrix")
      res
}


"plot.correlog"<-function (x,type,xlab,ylab,main,...) {
    if (!inherits(x, "correlog")) stop("Object must be of class 'correlog'")
    if (missing(main)) main<-paste(attributes(x)$Method," = f(distance classes)",sep="")
    if (missing(type)) type<-"b"
    if (missing(ylab)) ylab<-attributes(x)$Method
    if (missing(xlab)) xlab<-"distance classes"
    plot(x[,1:2,drop=FALSE],type=type,xlab=xlab,ylab=ylab,main=main,xaxt="n",...)
    inc<-(x[2,1]-x[1,1])/2
    breaks <- pretty(c(x[1,1]-inc,x[length(x[,1]),1]+inc), n = length(x[,1]), min.n = 2)
    axis(1,at=breaks,...)
    points(x[x[,3]<0.05,1:2,drop=FALSE],pch=19,col="red",cex=2)
}

"print.correlog"<-function (x,...) {
    if (!inherits(x, "correlog")) stop("Object must be of class 'correlog'")
    cat(attributes(x)$Method,"\n")
    attributes(x)<-attributes(x)[1:2]
    print(x[,,drop=FALSE])
}

