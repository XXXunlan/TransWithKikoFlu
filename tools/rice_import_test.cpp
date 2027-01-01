#include "../ios/Runner/Rice/Import.hpp"
#include <cassert>
#include <string>
#include <iostream>
int main(int argc,char**argv){
    if(argc!=3) return 2;
    char dir[]="/tmp/twkf-test-XXXXXX";
    if(!mkdtemp(dir)||chdir(dir))return 1;
    importer::Paths p={"installed","work","first","second"};
    auto run=[&](const char*a,const char*b=nullptr) {
        int last=0;
        int next=importer::run(p,a,b,[&](int percent,int part){
            assert(percent>last&&percent<=100);last=percent;
            assert(part>=0&&part<=2);
        });
        assert(last==100);
        return next;
    };
    auto fails=[&](const char*a,const char*b=nullptr) {
        bool caught=false;
        try {run(a,b);}catch(const std::exception&){caught=true;}
        assert(caught&&access(p.temp,F_OK)!=0);
    };
    assert(run(argv[2])==1); assert(access(p.two,F_OK)==0);
    assert(run(argv[1])==0);assert(access(p.model,F_OK)==0&&access(p.two,F_OK)!=0);
    std::cout<<"Part 2 then 1 passed\n"<<std::flush;
    fails(argv[2],argv[2]);
    FILE *broken=fopen("bad","wb");fputs("incomplete",broken);fclose(broken);
    fails("bad");fails("missing");
    assert(access(p.model,F_OK)==0);
    assert(run(argv[1])==2);
    fails("bad");assert(access(p.one,F_OK)==0);
    assert(run(argv[2])==0); assert(access(p.one,F_OK)!=0);
    std::cout<<"Part 1 then 2, duplicate and incomplete file checks passed\n"<<std::flush;
    assert(run(argv[2],argv[1])==0);
    std::cout<<"Two-file path passed\n";
    unlink("bad");unlink(p.model);chdir("/");rmdir(dir);
}
